class_name Cabaran
extends RefCounted
## The short run ("Cabaran", a challenge): the same kampung, played against the sun.
##
## The player's own kampung has no end and nothing is lost in it. A run is the opposite: one place, one list of tasks
## and three times to beat. It is over in two or three game days. Whoever finishes takes a trophy home, a decoration
## that cannot be bought (Piala): its plain look for bronze, a finer one for silver, the full prize for gold.
##
## A run has a save of its own (SaveFile.slot "run"), so the player's kampung is never touched by one, and a run
## that was left can be gone back into. Main.go_run and Main.go_home change between the two.
##
## Every run is harder and faster than the kampung (RULES and KIT):
##   kit    the stores are fuller at the start, so the first minutes are spent building, not waiting
##   grow   newcomers come this many times sooner
##   work   everybody works this many times faster...
##   eat    ...and eats this many times more
##   Nobody is easy-going: the hungry and the homeless leave. Tigers and pirates do not wait until the kampung
##   keeps guards. The night goes by fast whatever the settings say.
## Each challenge adds one rule of its own ("rules" in ALL, told to the player as its twist):
##   tiger  the chance of a tiger each night (otherwise the place's own, Terrain.SITES)
##   raid   from this day on pirates land every night, whatever the palace is
##   storm  the long rain breaks on the morning of this day, with its flood (and lightning)
##   eat    a hungrier place than the others
##
## The tasks are a list like D.QUESTS and are checked the same way (Game.quest_progress), in order; one that is
## already met when its turn comes is passed at once, so building ahead loses nothing. Its reward is paid without
## being claimed. The last task stops the clock, and the time decides the medal (MEDAL); after the bronze time the run
## is lost. The lists were cut so that the auto-player finishes each a little inside the gold time.

const ORDER := ["pelabuhan", "gunung", "pulau", "rimba", "sungai"]
const GRAND := "astaka_juara"          ## the trophy for whoever has won all five (its look: the least of the five medals)
## ("walk": the tasks and the medal times were set on a land of 48 tiles; on a larger one everything is as much
## farther from the palace, and people step out as much faster, so that a run takes what it took)
const RULES := {"grow": 2.0, "work": 1.25, "eat": 1.25, "walk": Terrain.N / 48.0}
const KIT := {"padi": 160.0, "ikan": 40.0, "kayu": 280.0, "emas": 140.0, "air": 40.0}
const RAIDERS := 3
const STORM_AT := 0.12                 ## the hour a run's storm breaks
## Seconds of game time within which the last task earns gold, silver and bronze: before the kampung goes to bed on
## the second day, by the end of work on the third, and three days to the minute. (A challenge may have its own under
## "medal".) No festival falls in that time: the first one is on day 4.
const MEDAL := [1125.0, 1755.0, 2160.0]

const ALL := {
	# Kuala Melaka: a harbour and a full chest, before the pirates come for it
	"pelabuhan": {"site": 0, "trophy": "rumah_api", "icon": "trade", "rules": {"raid": 2, "tiger": 0.3},
		"tasks": [["build", "sawah", 1, {"kayu": 30}], ["build", "jeti", 1, {"kayu": 30}], ["pop", "", 10, {"padi": 40}], ["istana", "", 2, {"kayu": 80, "emas": 40}],
			["build", "gudang", 1, {"kayu": 60}], ["pop", "", 20, {"emas": 60}], ["istana", "", 3, {"kayu": 120, "emas": 80}], ["build", "pelabuhan", 1, {"emas": 60}],
			["stat", "trades", 2, {}], ["have", "emas", 450, {}]]},
	# Kinabalu: a town where rice grows badly and the cold makes everybody hungry
	"gunung": {"site": 1, "trophy": "taman_rafflesia", "icon": "tree", "rules": {"eat": 1.6, "tiger": 0.4},
		"tasks": [["build", "balak", 1, {"kayu": 30}], ["build", "pemburu", 1, {"padi": 30}], ["stat", "hunts", 4, {"emas": 30}], ["pop", "", 12, {"padi": 40}], ["istana", "", 2, {"kayu": 80, "emas": 40}],
			["build", "kandang", 1, {"padi": 40}], ["stat", "upgrades", 3, {"emas": 60}], ["build", "kebun", 1, {"kayu": 60}], ["pop", "", 24, {"emas": 60}], ["seri", "", 12, {"kayu": 80}],
			["istana", "", 3, {}], ["pop", "", 30, {}]]},
	# Langkawi: a kitchen for the whole island, through the monsoon
	"pulau": {"site": 2, "trophy": "tugu_helang", "icon": "food", "rules": {"storm": 2, "tiger": 0.25},
		"tasks": [["build", "jeti", 1, {"kayu": 30}], ["build", "ladang", 1, {"kayu": 20}], ["build", "warung", 1, {"padi": 30}], ["pop", "", 12, {"padi": 40}], ["stat", "meals", 16, {"emas": 40}],
			["istana", "", 2, {"kayu": 80, "emas": 40}], ["build", "tabib", 1, {"emas": 30}], ["build", "taman", 1, {"kayu": 60}], ["pop", "", 24, {"emas": 60}], ["stat", "meals", 80, {"emas": 40}],
			["happy", "", 64, {}], ["pop", "", 28, {}]]},
	# Taman Negara: the tiger comes every night, and two of them must be driven off
	"rimba": {"site": 3, "trophy": "tugu_harimau", "icon": "shield", "rules": {"tiger": 1.0},
		"tasks": [["build", "pemburu", 1, {"padi": 30}], ["build", "balak", 1, {"kayu": 60}], ["pop", "", 10, {"padi": 40}], ["istana", "", 2, {"kayu": 120, "emas": 40}],
			["build", "menara", 1, {"kayu": 80, "padi": 40, "emas": 30}], ["build", "gelanggang", 1, {"padi": 60, "emas": 30}], ["troops", "", 2, {"emas": 40}], ["stat", "hunts", 3, {"emas": 30}], ["stat", "tigers", 1, {"emas": 60}], ["pop", "", 20, {"emas": 40}],
			["stat", "tigers", 2, {}], ["pop", "", 26, {}]]},   # (no third warrior: that one asks for tin, and so for a mine)
	# Rajang: three peoples under one roof, and the river in flood
	"sungai": {"site": 4, "trophy": "tempayan_naga", "icon": "harmony", "rules": {"storm": 2, "tiger": 0.35},
		"tasks": [["build", "balak", 1, {"kayu": 30}], ["build", "jeti", 1, {"kayu": 30}], ["pop", "", 10, {"padi": 40}], ["istana", "", 2, {"kayu": 80, "emas": 40}], ["build", "rumah_panjang", 1, {"padi": 40}],
			["comm", "", 2, {"kayu": 60, "emas": 40}], ["build", "kedai_tuak", 1, {"emas": 40}], ["comm", "", 3, {"emas": 60}], ["pop", "", 24, {"emas": 40}],
			["happy", "", 66, {}], ["pop", "", 28, {}]]},
}

## The challenge chosen on the title screen: the next new game is a run of it (Game.new_game takes it).
static var pending := ""

var id := ""
var def := {}
var tasks: Array = []       ## [id, kind, argument, number, reward] like D.QUESTS
var t := 0.0                ## seconds of game time since it began
var over := ""              ## "" still running, "won", "lost"
var medal := 0              ## 3 gold, 2 silver, 1 bronze, once it is won
var fresh := {}             ## what winning it brought that was not there before (Piala.record)
var briefed := false        ## the player has read what it asks: the clock runs
var _raided := 0            ## the day of the last landing

static func make(which: String) -> Cabaran:
	if not ALL.has(which):
		return null
	var c := Cabaran.new()
	c.id = which
	c.def = ALL[which]
	for k in (c.def["tasks"] as Array).size():
		var q: Array = c.def["tasks"][k]
		c.tasks.append(["cab_%s_%d" % [which, k], q[0], q[1], q[2], q[3]])
	return c

## The run a new game is to be, if one was chosen.
static func take() -> Cabaran:
	var c := make(pending) if SaveFile.slot == "run" else null
	pending = ""
	return c

static func times(which: String) -> Array:
	return ALL[which].get("medal", MEDAL)

static func site_of(which: String) -> int:
	return int(ALL[which]["site"]) if ALL.has(which) else 0

## The run that was left unfinished on this device ("" when there is none).
static func unfinished() -> String:
	var was := SaveFile.slot
	SaveFile.slot = "run"
	var d := SaveFile.newest()
	SaveFile.slot = was
	var r = d.get("run")
	return str(r.get("id", "")) if typeof(r) == TYPE_DICTIONARY and ALL.has(str(r.get("id", ""))) else ""

func rule(k: String, d: float) -> float:
	return float((def["rules"] as Dictionary).get(k, RULES.get(k, d)))

static func kit() -> Dictionary:
	return KIT

## The medal a finish at this second earns (0: too late).
func medal_at(secs: float) -> int:
	var m := times(id)
	return 3 if secs <= float(m[0]) else (2 if secs <= float(m[1]) else (1 if secs <= float(m[2]) else 0))

## The best medal still to be had, and the seconds until it is gone.
func medal_now() -> int:
	return medal_at(t)

func left() -> float:
	var m := medal_now()
	return maxf(0.0, float(times(id)[3 - m]) - t) if m > 0 else 0.0

func tick(g: Game, dt: float) -> void:
	if over != "" or not briefed:
		return
	t += dt
	if g.quest >= tasks.size():
		_end(g, "won")
		return
	if t >= float(times(id)[2]):
		_end(g, "lost")
		return
	var day := int(rule("raid", 0.0))
	if day > 0 and _raided < g.day and g.day >= day and g.raid_hour() and not g.agents.has_foe():
		_raided = g.day
		g.agents.spawn_raid(RAIDERS)
		g.spot.emit(L.t("raid_warn"), 1, g.agents.foe_at)
		g.alert.emit(true)

## Dawn of a new day (after Hazard has made its own plans).
func new_day(g: Game) -> void:
	if over == "" and g.day == int(rule("storm", 0.0)):
		g.haz.storm_at = STORM_AT

func _end(g: Game, how: String) -> void:
	over = how
	medal = medal_at(t) if how == "won" else 0
	fresh = Piala.record(id, medal, t)
	SaveFile.clear()   # a run that is over cannot be gone back into
	g.run_over.emit()

func to_save() -> Dictionary:
	return {"id": id, "t": snappedf(t, 0.1), "raided": _raided, "briefed": briefed}

static func from_save(d) -> Cabaran:
	if typeof(d) != TYPE_DICTIONARY:
		return null
	var c := make(str(d.get("id", "")))
	if c != null:
		c.t = float(d.get("t", 0.0))
		c._raided = int(d.get("raided", 0))
		c.briefed = bool(d.get("briefed", true))
	return c

# ---------- words ----------

static func title(which: String) -> String:
	return L.t("cab_" + which)

## What a task asks, in the player's language (the list is made of the same few kinds, so the words are too).
static func task_text(q: Array) -> String:
	var n := int(q[3])
	match str(q[1]):
		"build":
			return L.t("cab_t_build", [L.t("b_" + str(q[2]))]) if n <= 1 else L.t("cab_t_build_n", [n, L.t("b_" + str(q[2]))])
		"stat":
			return L.t("cab_t_" + str(q[2]), [n])
		"have":
			return L.t("cab_t_have", [n, L.t(str(q[2]))])
	return L.t("cab_t_" + str(q[1]), [n])

## Seconds as a clock: 12:05.
static func clock(secs: float) -> String:
	var s := int(ceilf(maxf(0.0, secs)))
	return "%d:%02d" % [s / 60, s % 60]
