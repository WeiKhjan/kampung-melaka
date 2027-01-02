class_name Festival
extends Node3D
## The kampung's calendar and its stage director. A short year of YEAR game days holds every community's feasts; when
## one comes round, its people take the day off and this node leads them (Agents.Unit.director) through the day: eve,
## morning worship, the scene the feast is known for, the evening. What each feast looks like is written in
## fest_acts.gd; weddings, births and funerals are in events.gd and use the same stage.
## Nothing here shows a deity or a prophet, quotes scripture or sings a call to prayer.

const YEAR := 30
const FIRST_DAY := 4        # no feast before this day; the founders' own great feast falls on it
const ALL := ["melayu", "cina", "india", "kadazan", "iban"]
# yd: day of the year. comm: who celebrates. off: from when to when they do not work (day fraction, negative = before
# dawn). big: fireworks and the grand evening. half: a quiet one. music and card: ids in sfx.gd and cards.gd.
const CAL := [
	{"id": "ponggal", "yd": 2, "comm": ["india"], "off": [-0.05, 0.16], "decor": "ponggal", "pal": "thaipusam", "music": "fest_thaipusam", "card": "kolam"},
	{"id": "thaipusam", "yd": 4, "comm": ["india"], "off": [-0.05, 0.24], "decor": "thaipusam", "pal": "thaipusam", "music": "fest_thaipusam", "card": "thaipusam", "major": true},
	{"id": "cny", "yd": 6, "comm": ["cina"], "off": [-0.05, 0.5], "decor": "cny", "pal": "cny", "music": "fest_cny", "card": "cny", "big": true, "major": true},
	{"id": "chapgoh", "yd": 8, "comm": ["cina"], "off": [0.0, 0.0], "decor": "lantern", "pal": "cny", "music": "fest_cny", "card": "cny"},
	{"id": "raya", "yd": 10, "comm": ["melayu"], "off": [-0.05, 0.5], "decor": "raya", "pal": "raya", "music": "fest_raya", "card": "raya", "big": true, "major": true},
	{"id": "qingming", "yd": 12, "comm": ["cina"], "off": [-0.05, 0.2], "decor": "", "pal": "cny", "music": "fest_mourning", "card": "qingming"},
	{"id": "fair", "yd": 14, "comm": ALL, "off": [0.41, 0.5], "decor": "founding", "pal": "kaamatan", "music": "fest_national", "card": "gotong_royong"},
	{"id": "kaamatan", "yd": 15, "comm": ["kadazan"], "off": [-0.05, 0.5], "decor": "kaamatan", "pal": "kaamatan", "music": "fest_kaamatan", "card": "kaamatan_fest", "big": true, "major": true},
	{"id": "gawai", "yd": 16, "comm": ["iban"], "off": [-0.05, 0.5], "decor": "gawai", "pal": "gawai", "music": "fest_gawai", "card": "gawai_fest", "big": true, "major": true},
	{"id": "haji", "yd": 17, "comm": ["melayu"], "off": [-0.05, 0.2], "decor": "raya", "pal": "raya", "music": "fest_raya", "card": "raya"},
	{"id": "duanwu", "yd": 18, "comm": ["cina"], "off": [0.1, 0.3], "decor": "", "pal": "cny", "music": "fest_cny", "card": "cny"},
	{"id": "sultan", "yd": 19, "comm": ALL, "off": [-0.05, 0.1], "decor": "founding", "pal": "raya", "music": "fest_national", "card": "silat"},
	{"id": "ghost", "yd": 21, "comm": ["cina"], "off": [0.0, 0.0], "decor": "", "pal": "cny", "music": "fest_cny", "card": "wayang_kulit"},
	{"id": "sukan", "yd": 20, "comm": ALL, "off": [-0.05, 0.53], "decor": "founding", "pal": "raya", "music": "fest_national", "card": "sepak_raga"},   # Sports Day (sport_day.gd)
	{"id": "founding", "yd": 22, "comm": ALL, "off": [-0.05, 0.5], "decor": "founding", "pal": "raya", "music": "fest_national", "card": "national", "big": true, "major": true},
	{"id": "maulid", "yd": 24, "comm": ["melayu"], "off": [0.0, 0.0], "decor": "raya", "pal": "raya", "music": "fest_raya", "card": "kompang"},
	{"id": "autumn", "yd": 25, "comm": ["cina"], "off": [0.0, 0.0], "decor": "lantern", "pal": "cny", "music": "fest_cny", "card": "cny"},
	{"id": "theemithi", "yd": 26, "comm": ["india"], "off": [0.34, 0.5], "decor": "thaipusam", "pal": "thaipusam", "music": "fest_thaipusam", "card": "theemithi"},
	{"id": "deepavali", "yd": 27, "comm": ["india"], "off": [-0.05, 0.5], "decor": "deepavali", "pal": "deepavali", "music": "fest_deepavali", "card": "deepavali", "big": true, "major": true},
	{"id": "solstice", "yd": 30, "comm": ["cina"], "off": [0.0, 0.0], "decor": "", "pal": "cny", "music": "fest_cny", "card": "kuih"},
]
const FOUNDER_FEAST := {"melayu": "raya", "cina": "cny", "india": "deepavali", "kadazan": "kaamatan", "iban": "gawai"}
const FAITH := {"melayu": "masjid", "cina": "tokong", "india": "kuil", "kadazan": "kaamatan", "iban": "gawai"}
const SERI_MAX := 18
const OFF_SHARE := 1.0         # the whole community rests for its feast (owner's rule); below 1 only that part of a young kampung would
const SLOTS := ["r", "l", "both", "head", "back", "shoulder", "waist", "prop", "prop2"]

const GO := 0        # walking to the mark
const AT := 1        # at the mark
const MARCH := 2     # moved by a procession, or carried (FireCart)

## One performer: a villager on loan, or an extra (children, kin, players).
class Part extends RefCounted:
	var u: Agents.Unit
	var extra := ""            # "" a villager; "kid", "kin", or the kind of a special player
	var mode := GO
	var act: Act
	var anim := "idle"
	var walk := "walk"
	var goal := Vector2.ZERO
	var lift := 0.0
	var face := 99.0           # world angle at the mark; 99 = as they arrive
	var seat := ""
	var items := {}
	var off := 0.0             # seconds ahead of the act's clock
	var own_time := false      # true: their own timer instead of the act's clock
	var inside := false        # goes in through the door and out of sight
	var speed := 1.15
	var dressed := false
	var back := 0.0            # place in a procession
	var side := 0.0
	var next: Array = []       # more [anim, seconds] to go through at the mark, in turn
	var next_t := 0.0
	var next_k := 0
	var again := 0.0
	var turn := 99.0           # turned to somebody they talk with (FestTalk), instead of `face`; 99 = to nobody
	var say := ""              # ...and what they do meanwhile ("talk", "listen"), instead of `anim`
	var walled := false        # their mark is in the walls of some building, and was from the start

## Something going on: a scene, a procession. Subclasses are in fest_acts.gd.
const BODY := Vector2(0.1, 0.1)   # so much ground somebody takes who stands

class Act extends RefCounted:
	var f: Festival
	var t := 0.0
	var parts: Array[Part] = []
	var props: Array[Node3D] = []
	var key := ""              # what the camera and the closed scenes know it by
	var topic := ""            # what the people in it talk about, where the day's feast does not say it (Says)
	var own := false          # of the feast or the family event that the day is named after (not an evening's story, a bath in the river)
	var over := false
	var tick_cb := Callable()  # called every step with (act, dt)
	var mid := Vector3.ZERO
	var until := 9.0           # hour at which it ends by itself (scenes started by other scenes)
	var bare: Array = []       # where its people stand: no shrub there meanwhile (clear)
	## Nobody stands in a shrub: what grows just there is gone for as long as the scene lasts. (In a Cabaran it is as it was.)
	func clear(at: Vector2, half := BODY, rot := 0.0) -> void:
		if f.g.run != null:
			return
		for e: Array in bare:
			if (e[0] as Vector2).distance_squared_to(at) < 0.0025 and e[1] == half:
				return
		bare.append([at, half, rot])
		_grow(bare[-1], true)
	func _grow(e: Array, down: bool) -> void:
		if e[1] == BODY:
			f.g.terrain.mown(e[0], e[1], e[2], down)
		else:
			Turf._bare(f.g.terrain, e, down)
	func start(_snap: bool) -> void: pass
	func tick(_dt: float) -> void: pass
	func where() -> Vector3: return mid

## A place to perform: a building, or open ground of the same size with the same coordinates.
class Venue:
	var b: Game.Bld
	var o := Vector2.ZERO
	var w := 4.0
	var d := 4.0
	var rot := 0.0
	func at(x: float, z: float) -> Vector2:
		var q := Vector2(x - w * 0.5, z - d * 0.5)
		return o + Vector2(w * 0.5, d * 0.5) + Vector2(q.x * cos(rot) + q.y * sin(rot), -q.x * sin(rot) + q.y * cos(rot))
	func lvl() -> int:
		return b.lvl if b != null else 0
	func mid3() -> Vector3:
		return Vector3(o.x + w * 0.5, 0, o.y + d * 0.5)

var g: Game
var main: Node
var year_off := 0
var held := {}                 # festival id -> how many times it has been kept here
var acts: Array[Act] = []
var pool: Array[Part] = []     # extras between two scenes
var leaving: Array[Part] = []
var fw: Fireworks
var strew             # what is scattered by hand and lies where it fell (paper money, petals, rice)
var events
var threads          # stories that follow from what has happened, and evenings of the arts
var nights            # what goes on out of doors after dinner
var pentas: Pentas             # one visiting pair, even when the player has built several stages
var today := {}                # the entry of CAL that is on, {} = none
var tomorrow := {}
var _day := -1
var _off_was := false   # were the feast's hours on at the last look
var _plan: Array = []          # [t0, t1, Callable, key, act or null, done]
var _decor: Array[Node3D] = []
var _decor_for := ""
var _decor_of: Array = []      # what each is put up at: [building, i, j, turn]
var _music := ""
var _slow := 0.0
var _look := false
var _quota := 1.0              # part of the celebrating community that is off work today
var _lift := 0.0               # happiness given by the last feasts
var _lift_day := -9
var _told := ""
var _venue := {}
var _shut := {}
var _hint := ""                # what would have made the feast grander ("" = nothing)
var _fed := false
var hosting := 0.0             # seconds left of a feast given from the hall
var forced := ""               # --fest=
var _snap := false
var snap_for := 0              # frames during which everybody is put straight on their mark (loading, review)
var _serial := 0

static func entry(id: String) -> Dictionary:
	for e: Dictionary in CAL:
		if e["id"] == id:
			return e
	return {}

static func open(game: Game) -> Festival:
	var f := Festival.new()
	f.name = "Festival"
	game.add_child(f)
	f.setup(game)
	return f

func setup(game: Game) -> void:
	g = game
	main = g.get_parent()
	forced = main.arg("fest")
	_look = main.arg("look") != ""
	g.stats["fests"] = int(g.stats.get("fests", 0))
	AnimsStage.install()
	AnimsRite.install()
	events = Events.new()
	events.f = self
	events.g = g
	events.forced = main.arg("event")
	Threads.install()
	threads = Threads.new()
	threads.f = self
	threads.g = g
	threads.forced = main.arg("story")
	g.kisah.forced = main.arg("kisah")
	nights = Nights.new()
	nights.f = self
	nights.g = g
	nights.th = threads
	nights.forced = main.arg("night")
	fw = Fireworks.make()
	add_child(fw)
	fw.bang.connect(_bang)
	strew = Strew.new()
	strew.g = g
	add_child(strew)
	if held.is_empty() and year_off == 0:
		first_year()

func _bang(at: Vector3, big: bool) -> void:
	if main.sfx != null:
		main.sfx.play_at("firework_burst_big" if big else "firecracker_string", at, 0.8 if big else 0.5)

## The founders' own feast comes first.
func first_year() -> void:
	var yd: int = entry(FOUNDER_FEAST[g.founder()])["yd"]
	year_off = posmod(yd - FIRST_DAY, YEAR)

# ---------- calendar ----------

func yd(day: int) -> int:
	return posmod(day - 1 + year_off, YEAR) + 1

## The feast kept on a game day, {} if there is none or nobody here keeps it.
func on_day(day: int) -> Dictionary:
	if day < FIRST_DAY:
		return {}
	var y := yd(day)
	for e: Dictionary in CAL:
		if int(e["yd"]) == y and _kept(e):
			return e
	return {}

func _kept(e: Dictionary) -> bool:
	return lacks(e) == ""

## What the kampung is without, so that nobody here keeps this feast yet ("" = it is kept): "run" (a short run), a
## number of people, "comm" (three of its community), or the id of a building.
func lacks(e: Dictionary) -> String:
	var comms: Array = e["comm"]
	if str(e["id"]) == "sukan":   # (not in a short run, whose days are counted)
		return "run" if g.run != null else ("4" if g.pop < 4 else "")
	if comms.size() > 1:
		return "8" if g.pop < 8 else ""
	if int(g.comm.get(comms[0], 0)) < 3:
		return "comm"
	var place := needs_place(e["id"])
	return place if place != "" and g.find(place) == null else ""

## The building without which a feast cannot be kept at all ("" = none).
static func needs_place(id: String) -> String:
	match id:
		"qingming": return "kubur_cina"
		"theemithi", "thaipusam": return "kuil"
	return ""

## The next feast after a day: [entry, how many days ahead].
func next_after(day: int) -> Array:
	for k in range(1, YEAR + 1):
		var e := on_day(day + k)
		if not e.is_empty():
			return [e, k]
	return []

## The day fraction counted from this morning: the last bit of the night before belongs to the new day.
func hour() -> float:
	var t: float = g.sky.t
	if t >= D.WAKE_AT - 0.001:
		return t - 1.0
	return t

func eve_of() -> Dictionary:
	return tomorrow if hour() > 0.28 else {}

## True while the villager's community is off work for its feast (see Agents.on_holiday).
func off_work(u: Agents.Unit) -> bool:
	if events != null and events.mourns(u):
		return true
	if today.is_empty() or not (today["comm"] as Array).has(u.comm):
		return false
	var h := hour()
	var o: Array = today["off"]
	return h >= float(o[0]) and h < float(o[1]) and (_quota >= 1.0 or hash(u.get_instance_id()) % 100 < _quota * 100.0)

## With OFF_SHARE below 1, a kampung where nearly everybody belongs to the celebrating community would keep part of
## it at work. The owner's rule is that the whole community rests, so the share is 1 and everybody is off.
func _refresh_quota() -> void:
	_quota = 1.0
	if today.is_empty() or (today["comm"] as Array).size() > 1:
		return
	var n := 0
	for c: String in today["comm"]:
		n += int(g.comm.get(c, 0))
	var most := OFF_SHARE if main.arg("off") == "" else float(main.arg("off"))   # --off=0.5: try another share (checks)
	_quota = clampf(most * g.pop / maxf(1.0, n), most, 1.0)

## Workplaces whose people are all away at their feast.
func shut(b: Game.Bld) -> bool:
	return _shut.has(b)

func _refresh_shut() -> void:
	_shut.clear()
	_refresh_quota()
	if today.is_empty():
		return
	var h := hour()
	var o: Array = today["off"]
	if h < float(o[0]) or h >= float(o[1]):
		return
	var open_ := {}
	for u in g.agents.folk:
		if u.work != null:
			if off_work(u) and not g.selling.minds(u):   # (with OFF_SHARE most of a young village goes on working: its workplaces are not shut)
				_shut[u.work] = true
			else:
				open_[u.work] = true
	for b: Game.Bld in open_:
		_shut.erase(b)

## The picture key of the feast that is on (see FestUI).
func sign_of() -> String:
	return str(today.get("id", "raya"))

# ---------- what a feast gives ----------

func happy_bonus() -> float:
	var age := (g.day - _lift_day) + clampf(hour(), 0.0, 1.0)
	return (_lift * clampf(1.0 - (age - 1.0) / 1.2, 0.0, 1.0) if age > 1.0 else _lift) + (3.0 if hosting > 0.0 else 0.0) + (events.lift() if events != null else 0.0)

func seri_bonus() -> int:
	return mini(SERI_MAX, held.size())

## What the kampung has for this feast: worship, hall, food. Returns [happiness, first thing missing].
func worth(e: Dictionary) -> Array:
	var comms: Array = e["comm"]
	var v := 4.0
	var miss := ""
	if g.find("balai") != null:
		v += 3.0
	else:
		miss = "balai"
	if comms.size() == 1:
		if g.find(FAITH[comms[0]]) != null:
			v += 3.0
		else:
			miss = FAITH[comms[0]]
	if g.food() >= g.pop * 2.0:
		v += 1.0
	if float(g.res["makanan"]) >= 2.0:
		v += 2.0
	elif miss == "":
		miss = "makanan"
	if e.get("big", false):
		v += 2.0
	if not e.get("major", false):
		v *= 0.6
	return [v, miss]

func _give(e: Dictionary) -> void:
	var w := worth(e)
	var share := 1.0
	var comms: Array = e["comm"]
	if comms.size() == 1:
		share = clampf(0.45 + float(g.comm.get(comms[0], 0)) / maxf(1.0, g.pop), 0.45, 1.0)
	_lift = float(w[0]) * share
	_lift_day = g.day
	_hint = w[1]
	var id: String = e["id"]
	if not held.has(id):
		g.toast.emit(L.t("fest_seri", [L.t("fest_" + id)]), 2)
		g.story.note("fest", ["f:" + id])
	held[id] = int(held.get(id, 0)) + 1
	g.stats["fests"] = int(g.stats.get("fests", 0)) + 1
	g.recompute(false)

## The feast is cooked from the stores: a little, and never the last of it.
func _cook(e: Dictionary) -> void:
	for r: String in ["makanan", "tuak"]:
		if r == "tuak" and (e["comm"] as Array).has("melayu") and (e["comm"] as Array).size() == 1:
			continue
		var n := minf(3.0 if e.get("major", false) else 1.0, floorf(float(g.res[r]) * 0.25))
		if n > 0.0:
			g.res[r] = float(g.res[r]) - n

const HOST_COST := 12.0
## A feast given from the great hall at the player's wish. "" or the reason it cannot be.
func host_reason() -> String:
	if hosting > 0.0 or not today.is_empty():
		return "host_busy"
	for a: Act in acts:   # a wedding or a show has the hall just now
		if _in_hall(a):
			return "host_busy"
	if g.food() < HOST_COST + g.pop * 2.0:
		return "host_food"
	return ""

func _in_hall(a: Act) -> bool:
	return a is FestActs.Scene and (a as FestActs.Scene).v != null and (a as FestActs.Scene).v.mid3().distance_to(hall().mid3()) < 1.0

func host() -> bool:
	if host_reason() != "":
		return false
	var left := HOST_COST
	for r: String in D.FOOD:
		var take := minf(left, float(g.res[r]))
		g.res[r] = float(g.res[r]) - take
		left -= take
	hosting = 90.0
	var a := FestActs.table(self, hall(), ["long_feast"], ALL, 14)
	run(a, "host")
	run(FestActs.dance(self, hall(), "joget", ALL, 4), "host2")
	g.changed.emit()
	return true

# ---------- save ----------

func save() -> Dictionary:
	return {"off": year_off, "held": held, "lift": _lift, "lift_day": _lift_day, "ev": events.save(), "th": threads.save()}

## `d` is {} for a kampung saved before there were feasts.
func load_from(d: Dictionary) -> void:
	held = {}
	_lift = 0.0
	_lift_day = -9
	if d.has("off"):
		year_off = int(d["off"])
		for k: String in d.get("held", {}):
			held[k] = int(d["held"][k])
		_lift = float(d.get("lift", 0.0))
		_lift_day = int(d.get("lift_day", -9))
	else:
		first_year()
	events.load_from(d.get("ev", {}))
	threads.load_from(d.get("th", {}) if typeof(d.get("th")) == TYPE_DICTIONARY else {})

func restart() -> void:
	stop_all(true)
	held = {}
	_lift = 0.0
	_lift_day = -9
	_day = -1
	hosting = 0.0
	_told = ""
	events.clear()
	threads.clear()
	nights.clear()
	g.stats["fests"] = 0
	first_year()

# ---------- the day ----------

func _process(dt: float) -> void:
	if g == null or g.loading or not main.playing:
		return
	dt = minf(dt, 0.8)
	_slow -= dt
	if _slow <= 0.0:
		_slow = 0.5
		_direct()
		_stage_call()
	if is_instance_valid(pentas):
		pentas.tick(dt, main.rig.zoom)
	events.tick(dt)
	threads.tick(dt)
	nights.tick(dt)
	if hosting > 0.0:
		hosting -= dt
		if hosting <= 0.0:
			end("host")
			end("host2")
	for a: Act in acts.duplicate():
		a.t += dt
		if snap_for <= 0:
			_miss(a)
		a.tick(dt)
		if a.tick_cb.is_valid():
			a.tick_cb.call(a, dt)
		for p: Part in a.parts:
			_part(p, dt)
		if a.over:
			_close(a)
	_extras(dt)
	if snap_for > 0:
		snap_for -= 1
	if _look:   # review: --look=1 keeps the camera on the scene and lists what is on
		if Engine.get_process_frames() % 20 == 0:
			print("COST process %.2f ms, %d draw calls, %d k triangles, %d folk" % [Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0, Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME) / 1000.0, g.agents.folk.size()])
			for a in acts:
				var c := {}
				for p in a.parts:
					c[p.mode] = int(c.get(p.mode, 0)) + 1
				print("FEST h=%.2f %s at %s people=%d %s" % [hour(), a.key, a.where(), a.parts.size(), c])
		main.rig.target = scene_at()
		main.rig._has_goal = false

func _miss(a: Act) -> void:
	for k in range(a.parts.size() - 1, -1, -1):
		var u := a.parts[k].u
		if u.gone or u.ill > 0.0 or not is_instance_valid(u.node):
			let_go(a.parts[k])
			a.parts.remove_at(k)

## Twice a second: which day it is, what should be on now.
func _direct() -> void:
	var h := hour()
	if g.day != _day:
		_day = g.day
		_new_day()
	var off_now := not today.is_empty() and h >= float((today["off"] as Array)[0]) and h < float((today["off"] as Array)[1])
	if off_now != _off_was:   # the feast's hours begin or end: where the player chose whose work it is, they change over
		_off_was = off_now
		for b in g.blds:
			if not b.pref.is_empty() and b.workers > 0:
				g.agents.sync()
				break
	_refresh_shut()
	if fw.low != Prefs.low:
		fw.set_low(Prefs.low)
	# decorations go up in the afternoon before and come down the morning after
	var e := eve_of()
	var want: String = str(e["id"]) if not e.is_empty() and h > 0.3 else ""
	if want == "" and not today.is_empty():
		want = today["id"]
	if want == "" and _decor_for != "" and h < 0.06:
		want = _decor_for
	if want != _decor_for or _decor_stale():
		_decorate(want)
	RayaLamps.keep(self)
	for a: Act in acts:
		if a is FestActs.Scene:
			(a as FestActs.Scene).keep_up()
	if not e.is_empty() and _told != "%d" % g.day and h > 0.34:
		_told = "%d" % g.day
		g.toast.emit(L.t("fest_eve", [L.t("fest_" + str(e["id"]))]), 2)
	if not today.is_empty() and not _fed and h > 0.0:
		_fed = true
		_cook(today)
		_give(today)
	# music: softly from the evening before, and through the day
	var mus := ""
	if events.music() != "":
		mus = events.music()
	elif not today.is_empty() and h > -0.03 and h < 0.62:
		mus = today["music"]
	elif not e.is_empty() and h > 0.45 and h < 0.62 and e.get("major", false):
		mus = e["music"]
	if mus != _music and main.sfx != null:
		_music = mus
		if mus == "":
			main.sfx.clear_music(4.0)
		else:
			main.sfx.set_music(mus, 4.0)
	for a: Act in acts.duplicate():
		if h >= a.until:
			_close(a)
	for p: Array in _plan:
		if p[4] == null and not p[5] and h >= float(p[0]) and h < float(p[1]):
			if g.agents.has_foe():
				continue   # not while pirates are about
			p[5] = true
			_snap = h - float(p[0]) > 0.02
			if _snap:
				snap_for = 3
			var a: Act = (p[2] as Callable).call()
			if a != null:
				if hosting > 0.0 and _in_hall(a):   # the hall is wanted: the player's feast makes room
					hosting = 0.0
					end("host")
					end("host2")
				p[4] = a
				a.own = p.size() > 6
				run(a, p[3])
		elif p[4] != null and (h >= float(p[1]) or h < float(p[0]) - 0.02):
			var a: Act = p[4]
			p[4] = null
			_close(a)

func _new_day() -> void:
	for p: Array in _plan:
		if p[4] != null:
			_close(p[4])
	_plan.clear()
	_venue.clear()
	fw.sweep()   # the red paper of last night's crackers
	strew.sweep()   # and what was scattered at a funeral or on a grave
	today = on_day(g.day)
	tomorrow = on_day(g.day + 1)
	if forced != "":
		var e := entry(forced.get_slice(":", 0))
		if forced.ends_with(":eve"):
			today = {}
			tomorrow = e
		else:
			today = e
			tomorrow = {}
	_fed = _lift_day == g.day
	_hint = ""
	if not today.is_empty():
		for p: Array in FestActs.plan(self, today["id"], false):
			_plan.append([p[0], p[1], p[2], p[3] if p.size() > 3 else "", null, false, true])   # (a seventh: Act.own)
	if not tomorrow.is_empty():
		for p: Array in FestActs.plan(self, tomorrow["id"], true):
			_plan.append([p[0], p[1], p[2], p[3] if p.size() > 3 else "", null, false])
	LongMat.new_day(self)   # the mat of Gawai lies till the morning after
	for p: Array in RayaNights.before(self):   # the lamps of the last nights begin two evenings before the eve
		_plan.append([p[0], p[1], p[2], p[3], null, false])
	var n := _plan.size()
	events.new_day()
	if today.is_empty() and not events.now.is_empty():
		for p: Array in _plan.slice(n):
			p.append(true)
	g.kisah.plan_evening()   # the last evening of the kampung's own story has the evening before any show
	threads.new_day()
	nights.new_day()
	g.kisah.plan_day()   # ...and the scene of the chapter that is open takes what hours are left
	Weddings.new_day(self)   # the evening before a wedding, and the bangles: only where the day is still free
	Later.of("beginnings").new_day(self)   # a first bath in the river, and the small days of the hill rice and the yarn
	g.changed.emit()

func hint() -> String:
	return _hint

## The same act, with what its people talk about (Says).
static func about(a: Act, topic: String) -> Act:
	if a != null:
		a.topic = topic
	return a

func run(a: Act, key := "") -> void:
	if a == null:
		return
	a.f = self
	a.key = key
	acts.append(a)
	a.start(snap_for > 0)

func end(key: String) -> void:
	for a: Act in acts.duplicate():
		if a.key == key:
			_close(a)

func act(key: String) -> Act:
	for a in acts:
		if a.key == key:
			return a
	return null

func _close(a: Act) -> void:
	if not acts.has(a):
		return
	acts.erase(a)
	if a.has_method("closing"):   # (sports: a game puts its things away)
		a.call("closing")
	if a is FestActs.Many:
		a.stop_kids()
	for e: Array in a.bare:
		a._grow(e, false)
	a.bare.clear()
	for p in a.parts:
		let_go(p)
	a.parts.clear()
	for n in a.props:
		if is_instance_valid(n):
			n.queue_free()
	a.props.clear()
	for p: Array in _plan:
		if p[4] == a:
			p[4] = null

func _stage_call() -> void:
	if is_instance_valid(pentas) and pentas.watching:
		return
	var id := Pentas.scheduled(today.get("id", ""), hour())
	if id != "":
		for b in g.blds:
			if b.id == "pentas_kecil" and b.woe == "" and not g.works.is_site(b):
				perform(b, id)
				return
	clear_stage()

func perform(b: Game.Bld, id: String) -> Pentas:
	if not Pentas.CAST.has(id) or b == null or b.id != "pentas_kecil" or b.woe != "" or not is_instance_valid(b.node) or g.works.is_site(b):
		return null
	if is_instance_valid(pentas) and pentas.programme == id and pentas.get_parent() == b.node:
		return pentas
	clear_stage()
	pentas = Pentas.new()
	b.node.add_child(pentas)
	pentas.setup(id)
	return pentas

func clear_stage() -> void:
	if is_instance_valid(pentas):
		pentas.hide()
		pentas.queue_free()
	pentas = null

func stop_all(now := false) -> void:
	clear_stage()
	for a: Act in acts.duplicate():
		_close(a)
	_plan.clear()
	fw.clear()
	_decorate("")
	if now:
		for l: Array in [pool, leaving]:
			for p: Part in l:
				p.u.node.queue_free()
			l.clear()
		Staged.Remains.sweep(get_tree())
	today = {}
	tomorrow = {}

## What the camera should look at when the chip is tapped.
func scene_at() -> Vector3:
	var a := day_scene()
	if a != null:
		return a.where()
	for want: String in ["main", "show", ""]:
		for k in range(acts.size() - 1, -1, -1):
			if (acts[k].key == want or want == "") and acts[k].where() != Vector3.ZERO:
				return acts[k].where()
	if not today.is_empty() and (today["comm"] as Array).size() == 1:
		var b := g.find(FAITH[today["comm"][0]])
		if b != null:
			return b.center()
	return hall().mid3()

## The scene under way that belongs to today's feast or family event; null if there is none at this moment.
func day_scene() -> Act:
	for want: String in ["main", "show", ""]:
		for k in range(acts.size() - 1, -1, -1):
			var a := acts[k]
			if a.own and not a.over and (a.key == want or want == "") and a.where() != Vector3.ZERO:
				return a
	return null

## What to tell and show a player who asks after today's feast or family event: [state, seconds, where].
##   "on"    a scene is under way at `where`
##   "soon"  the next one begins in `seconds` of the player's own time, at `where` if that is known already
##   "over"  it is all done for today
## where is Vector3.INF when there is nothing to look at yet: the camera should then stay where it is.
func status() -> Array:
	var on := day_scene()
	if on != null:
		return ["on", 0.0, on.where()]
	var h := hour()
	var first := 9.0
	for p: Array in _plan:
		if p.size() > 6 and p[4] == null and not p[5] and float(p[0]) > h:
			first = minf(first, float(p[0]))
	var where := Vector3.INF
	var hb = events.house(str(events.now.get("home", ""))) if not events.now.is_empty() else null
	if hb != null and g.blds.has(hb):
		where = hb.center()
	elif not today.is_empty():
		var fb := g.find(FAITH[today["comm"][0]]) if (today["comm"] as Array).size() == 1 else g.find("balai")
		if fb != null:
			where = fb.center()
	if first > 8.0:
		return ["over", 0.0, where]
	var pace := maxf(0.05, g.sky.speed) * maxf(0.05, Engine.time_scale)
	return ["soon", (first - h) * DaySky.DAY_LEN / pace, where]

# ---------- places ----------

func hall() -> Venue:
	var had: Venue = _venue.get("hall")
	if had == null or (had.b != null and (not g.blds.has(had.b) or not of(had.b).o.is_equal_approx(had.o) or had.rot != had.b.rot)):
		var b := g.find("balai")
		_venue.erase("hall")   # (open_ground would hand back the one that is gone)
		_venue["hall"] = of(b) if b != null else open_ground(4, 4, _heart(), "hall")
	return _venue["hall"]

## Where people come into the hall's square.
func hall_gate() -> Vector2:
	var v := hall()
	if v.b != null:
		for x: float in [2.0, 1.4, 2.6, 4.45]:
			var p := v.at(x, 4.45 if x < 4.0 else 2.6)
			if free_at(p):
				return p
		return g.door(v.b)
	var p := v.at(2.0, 3.6)
	return p if free_at(p) else _heart()

func gate_of(id: String) -> Vector2:
	var b := g.find(id)
	return g.door(b) if b != null else hall_gate()

func _heart() -> Vector2:
	var ist := g.find("istana")
	return g.door(ist) if ist != null else Vector2(Terrain.N, Terrain.N) * 0.5

func of(b: Game.Bld) -> Venue:
	var v := Venue.new()
	v.b = b
	v.w = b.plan().x   # tools: a turned building keeps its own plan
	v.d = b.plan().y
	v.o = Vector2(b.i + b.w() * 0.5, b.j + b.d() * 0.5) - b.plan() * 0.5
	v.rot = b.rot
	return v

func free_at(p: Vector2) -> bool:
	var t := Vector2i(floori(p.x), floori(p.y))
	return g.terrain.walkable(t.x, t.y) and not g.is_solid(t) and not g.is_tree(t.x, t.y) and g.terrain.tile(t.x, t.y) != Terrain.WATER and g.terrain.tile(t.x, t.y) != Terrain.JUNGLE and not (g.occ.has(t) and g.occ[t].id == "sawah")

## How much a tile is hidden from the camera, which looks from +x +z: buildings and trees stand in the line of sight.
func hidden(i: int, j: int, solemn := false) -> float:
	var h := 0.0
	_know()
	if not solemn:
		for b in _graves:   # no merry-making at the gate of a burial ground
			if Rect2(b.i - 2, b.j - 2, b.w() + 4, b.d() + 4).has_point(Vector2(i + 0.5, j + 0.5)):
				h += 3.0
	var ist := _palace   # (its door is asked for only near it: that is nine tiles of ten saved)
	if ist != null and i > ist.i - 8 and j > ist.j - 8 and i < ist.i + ist.w() + 8 and j < ist.j + ist.d() + 8 and g.door(ist).distance_to(Vector2(i + 0.5, j + 0.5)) < 3.0:
		h += 1.2   # the way in and out of the palace is kept clear
	for k in range(1, 5):
		for n in 3:
			var t := Vector2i(i + k + int(n == 1), j + k + int(n == 2))
			var tile := g.terrain.tile(t.x, t.y)
			if tile == Terrain.JUNGLE or (g.occ.has(t) and g.is_solid(t) and not (g.occ[t].id in LOW)):
				h += HID_BEHIND[k] * (1.0 if n == 0 else 0.4)
			elif tile == Terrain.ROCK:
				h += HID_ROCK[k]
			elif Gorge.on and Gorge.mast_at(t):   # the masts and ropes of a hanging bridge
				h += HID_MAST[k]
			elif tile == Terrain.SAND:
				h += 0.5 if k < 4 and float(Terrain.site().get("palms", 0.13)) > 0.1 else 0.1   # palms
	return h

const LOW := ["taman", "perigi", "pelita", "kubur", "kebun", "ladang", "kubur_india", "kubur_kadazan", "kubur_iban"]
const HID_BEHIND: Array[float] = [0.0, 1.0, 0.8, 0.5, 0.2]
const HID_ROCK: Array[float] = [0.0, 1.2, 1.0, 0.7, 0.3]
const HID_MAST: Array[float] = [0.0, 1.4, 1.2, 0.8, 0.3]

## A search for a place asks hidden() for every tile of the land: the burial grounds and the palace are looked up once for all of them.
## (Until the next picture, or until something is built or taken away.)
var _graves: Array[Game.Bld] = []    # the first of each kind
var _stones: Array[Game.Bld] = []    # all where nobody makes merry (Threads._solemn)
var _palace: Game.Bld
var _known := Vector3i(-1, 0, 0)
func _know() -> void:
	var now := Vector3i(Engine.get_process_frames(), g.blds.size(), g.next_uid)
	if now == _known:
		return
	_known = now
	_graves.clear()
	_stones.clear()
	_palace = null
	var had := {}
	for b in g.blds:
		if b.id == "istana" and _palace == null:
			_palace = b
		elif b.id in D.GRAVES:
			if not had.has(b.id):
				had[b.id] = true
				_graves.append(b)
			if b.id == "kubur" or b.id == "kubur_cina":
				_stones.append(b)

## High forest stands between this tile and the camera.
func _under_trees(i: int, j: int) -> bool:
	for k in range(1, 6):
		if g.terrain.tile(i + k, j + k) == Terrain.JUNGLE:
			return true
	return false

## The free ground of w x d tiles nearest to a point, or as nearly free as there is.
func open_ground(w: int, d: int, near: Vector2, key := "") -> Venue:
	if key != "" and _venue.has(key):
		return _venue[key]
	var best := Vector2i(int(near.x), int(near.y))
	var bs := 1e9
	for j in range(1, Terrain.N - d):
		for i in range(1, Terrain.N - w):
			var c := Vector2(i + w * 0.5, j + d * 0.5)
			var s := c.distance_to(near)
			if s >= bs:
				continue
			for q in w * d:
				if not free_at(Vector2(i + q % w + 0.5, j + q / w + 0.5)):
					s += 6.0
				else:
					s += hidden(i + q % w, j + q / w) * 9.0 / (w * d)
					if key == "pit" and _under_trees(i + q % w, j + q / w):   # the walk over the embers is to be seen
						s += 16.0 / (w * d)
					if g.occ.has(Vector2i(i + q % w, j + q / w)):
						s += 0.3
				if s >= bs:
					break
			if s < bs:
				bs = s
				best = Vector2i(i, j)
	var v := Venue.new()
	v.o = Vector2(best)
	v.w = w
	v.d = d
	if key != "":
		_venue[key] = v
	return v

## The dry spot beside water nearest to a point: [spot, direction to the water].
func bank(near: Vector2) -> Array:
	if _venue.has("bank"):
		return _venue["bank"]
	var best: Array = [near, Vector2(0, 1)]
	var bs := 1e9
	for j in range(2, Terrain.N - 2):
		for i in range(2, Terrain.N - 2):
			if not free_at(Vector2(i + 0.5, j + 0.5)):
				continue
			for q: Vector2i in [Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1), Vector2i(1, 0)]:
				if g.terrain.tile(i + q.x, j + q.y) == Terrain.WATER and g.terrain.tile(i + q.x * 2, j + q.y * 2) == Terrain.WATER and not g.terrain.bridge.has(Vector2i(i, j) + q):
					var side := Vector2i(q.y, q.x)
					var room := 0.0
					for s in [-1, 1]:
						if not free_at(Vector2(i + side.x * s + 0.5, j + side.y * s + 0.5)):
							room += 3.0
					var dd := Vector2(i, j).distance_to(near) + room + hidden(i, j) * 2.0
					if dd < bs:
						bs = dd
						best = [Vector2(i + 0.5, j + 0.5), Vector2(q)]
	_venue["bank"] = best
	return best

## Homes of a community, those with most of its people first.
func homes(comms: Array) -> Array[Game.Bld]:
	var n := {}
	for u in g.agents.folk:
		if u.home != null and comms.has(u.comm) and g.blds.has(u.home):
			n[u.home] = int(n.get(u.home, 0)) + 1
	var out: Array[Game.Bld] = []
	for b: Game.Bld in n:
		out.append(b)
	out.sort_custom(func(a: Game.Bld, b: Game.Bld) -> bool: return n[a] > n[b] if n[a] != n[b] else a.uid < b.uid)
	return out

## Clear ground of 3 x 2 tiles by the homes of a community, one patch for each of the first few. The patch is where
## the space before the door would be: its scenes stand at x -0.5 .. 2.5, z 2 .. 4 of the venue.
func yards(comms: Array) -> Array[Venue]:
	var key := "yards" + ",".join(comms)
	if _venue.has(key):
		return _venue[key]
	var out: Array[Venue] = []
	var used := {}
	var hs := homes(comms)
	var c := _heart()
	hs.sort_custom(func(a: Game.Bld, b: Game.Bld) -> bool: return g.door(a).distance_to(c) < g.door(b).distance_to(c))
	for b in hs:
		if out.size() >= 3:
			break
		if b.id == "istana" and hs.size() > 1:
			continue   # those who lodge at the palace do not keep open house at its gate
		var dr := g.door(b)
		var best := Vector2i(-1, -1)
		var bs := 14.0
		for j in range(int(dr.y) - 8, int(dr.y) + 8):
			for i in range(int(dr.x) - 9, int(dr.x) + 8):
				var s := Vector2(i + 1.5, j + 1.0).distance_to(dr)
				for q in 6:
					var t := Vector2i(i + q % 3, j + q / 3)
					if used.has(t) or not free_at(Vector2(t.x + 0.5, t.y + 0.5)):
						s = 99.0
						break
					s += hidden(t.x, t.y)
					if g.occ.has(t):
						s += 0.4   # rather beside the path than on it
				if s < 90.0:   # stand: the children and guests before it need ground too
					for q in 3:
						if not free_at(Vector2(i + q + 0.5, j + 2.5)):
							s += 2.0
				if s < bs:
					bs = s
					best = Vector2i(i, j)
		if best.x < 0:
			continue
		for q in 6:
			used[Vector2i(best.x + q % 3, best.y + q / 3)] = true
		var v := Venue.new()
		v.w = 2.0
		v.d = 2.0
		v.o = Vector2(best.x + 0.5, best.y - 2.0)
		out.append(v)
	_venue[key] = out
	return out

## The kampung's path grid, weighed anew for processions: they keep to where they can be seen and have room.
func _walk_grid() -> AStarGrid2D:
	if _venue.has("grid"):
		return _venue["grid"]
	var a := AStarGrid2D.new()
	a.region = g.grid.region
	a.cell_size = g.grid.cell_size
	a.offset = g.grid.offset
	a.diagonal_mode = g.grid.diagonal_mode
	a.update()
	for j in Terrain.N:
		for i in Terrain.N:
			var t := Vector2i(i, j)
			if g.grid.is_point_solid(t):
				a.set_point_solid(t)
				continue
			var w := 1.0 + hidden(i, j) * 1.2
			for q: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				if g.is_solid(t + q):
					w += 0.9
			a.set_point_weight_scale(t, w)
	_venue["grid"] = a
	return a

## A walking route through places: a smoothed line along the kampung's paths.
func route(stops: Array) -> PackedVector2Array:
	var raw := PackedVector2Array()
	for k in stops.size() - 1:
		var a := Vector2i(floori(stops[k].x), floori(stops[k].y))
		var b := Vector2i(floori(stops[k + 1].x), floori(stops[k + 1].y))
		if raw.is_empty():
			raw.append(stops[k])
		var grid := _walk_grid()
		if Gorge.on and a != b and (grid.is_point_solid(a) or grid.is_point_solid(b)) and Gorge.between(stops[k], stops[k + 1]):
			var round_ := Gorge.way(g.terrain, grid, a, b)   # (over the bridges, not straight on)
			for q in round_.size() - 1:
				raw.append(round_[q])
			raw.append(stops[k + 1])
			continue
		if a == b or grid.is_point_solid(a) or grid.is_point_solid(b):
			raw.append(stops[k + 1])
			continue
		var pts := grid.get_point_path(a, b)
		for q in range(1, pts.size()):
			if pts[q].distance_to(raw[raw.size() - 1]) > 0.3:
				raw.append(pts[q])
	for pass_ in 2:
		if raw.size() < 3:
			break
		var out := PackedVector2Array([raw[0]])
		for k in raw.size() - 1:
			out.append(raw[k].lerp(raw[k + 1], 0.25))
			out.append(raw[k].lerp(raw[k + 1], 0.75))
		out.append(raw[raw.size() - 1])
		raw = out
	return raw

# ---------- people ----------

func kids_max() -> int:
	return 5 if Prefs.low else 11

func kin_max() -> int:
	return 3 if Prefs.low else 7

func _count(what: String) -> int:
	var n := 0
	for a in acts:
		for p in a.parts:
			n += int(p.extra == what)
	for l: Array in [pool]:
		for p: Part in l:
			n += int(p.extra == what)
	return n

func at_leisure(u: Agents.Unit) -> bool:
	if u.director != null or u.led or u.ride != null or u.ill > 0.0 or u.gone or u.state in ["sleep", "home", "haul", "pickup", "ill_at", "ill_walk"]:   # (ride: in the landing boat just now)
		return false
	return (off_work(u) and not g.selling.minds(u)) or u.work == null or not g.on_shift(u.work)

## Someone for a part. who: "own" (of `comms`), "guest" (of the others), "any", "kid", "kin", or "@kind" for a
## special player. fem: -1 either, 0 a man, 1 a woman. null if nobody can come.
func cast(who: String, comms: Array, near: Vector2, fem := -1) -> Part:
	if who.begins_with("@"):
		return _extra(who.substr(1), "special", comms, near, fem)
	if who == "kid":
		return _extra("", "kid", comms, near, fem) if _count("kid") < kids_max() or _pooled("kid") else null
	if who == "elder":   # a grandparent, for whom a scene has a part of their own (Staged.Tale: "old")
		return _extra("", "elder", comms, near, fem) if _count("elder") < 3 or _pooled("elder") else null
	var best: Agents.Unit = null
	var bd := 1e9
	var keeper: Agents.Unit = null   # of a shop, and last of all of the market: only if there is nobody else for the part
	if who != "kin":
		for u in g.agents.folk:
			if ((who == "own" or who == "rest") and not comms.has(u.comm)) or (who == "guest" and comms.size() < 5 and comms.has(u.comm)):
				continue
			if fem >= 0 and u.fem != (fem == 1):
				continue
			if not at_leisure(u):
				if (keeper == null or keeper.work.id == "tukar") and g.selling.minds(u) and u.director == null and not u.led and u.ill <= 0.0 and not u.gone and not (u.state in ["sleep", "home", "haul", "pickup"]):
					keeper = u
				continue
			var d = u.pos.distance_to(near) + (0.0 if u.node.visible else 3.0)
			if d < bd:
				bd = d
				best = u
	if best != null:
		return _claim(best)
	if (who == "own" or who == "kin") and (_count("kin") < kin_max() or _pooled("kin")):   # (a relative who has come for the feast, before the market is left alone)
		return _extra("", "kin", comms, near, fem)
	return _claim(keeper) if keeper != null else null

## A villager by name, for a part that is theirs alone, whatever they were about (the evening is theirs): null only
## while they are ill or in another scene.
func take(u: Agents.Unit) -> Part:
	if u == null or u.gone or u.ill > 0.0 or u.director != null or not is_instance_valid(u.node) or u.state in ["ill_at", "ill_walk"]:
		return null
	return _claim(u)

func _pooled(what: String) -> bool:
	for p in pool:
		if p.extra == what:
			return true
	return false

func _claim(u: Agents.Unit) -> Part:
	g.agents._drop_load(u)
	g.agents._leave_place(u)
	u.mate = null
	u.foe = null
	u.lift = 0.0
	u.state = "idle"
	u.director = self
	u.node.visible = true
	Chars.set_seat(u.node, "")
	for s in ["both", "r"]:
		Chars.set_item(u.node, s, "")
	var p := Part.new()
	p.u = u
	p.own_time = false
	return p

func _extra(kind: String, what: String, comms: Array, near: Vector2, fem: int) -> Part:
	for k in pool.size():
		var q := pool[k]
		if q.extra == what and (kind == "" or q.u.kind == kind) and (what == "special" or (comms.has(q.u.comm) and (fem < 0 or q.u.fem == (fem == 1)))):
			pool.remove_at(k)
			_plain(q)
			return q
	_serial += 1
	var c: String = comms[_serial % comms.size()]
	var f := (_serial % 2 == 0) if fem < 0 else fem == 1
	if kind == "":
		kind = D.COMM_INFO[c]["f" if f else "m"]
	var u := Agents.Unit.new()
	u.kind = kind
	u.role = "extra"
	u.comm = c
	u.fem = f
	var age := 0 if what == "kid" else (2 if what == "elder" or (what == "kin" and _serial % 3 == 0) else 1)
	u.variant = _serial % VillageDress.count(kind, age)
	u.at = randf() * 10.0
	u.director = self
	u.pos = near
	var hs := homes([c])
	if not hs.is_empty():
		var bd := 1e9
		for b in hs:
			var d := g.door(b).distance_to(near)
			if d < bd:
				bd = d
				u.pos = g.door(b)
	u.pos += Vector2(randf_range(-0.2, 0.2), randf_range(-0.1, 0.2))
	u.node = Chars.make(kind, u.variant, age)
	Chars.set_person(u.node, 200000 + _serial)   # (who of the old kin comes with a walking stick)
	add_child(u.node)
	g.agents._place(u)
	var p := Part.new()
	p.u = u
	p.extra = what
	return p

## [kind, look, age, outfit set] of the relatives and children who come from elsewhere for tomorrow's feast or today's (_extra), for Ahead.
func coming() -> Array:
	var out: Array = []
	var e: Dictionary = today if tomorrow.is_empty() else tomorrow
	if e.is_empty() or g.run != null:
		return out
	var comms: Array = e["comm"]
	for k in range(1, 7):
		var n := _serial + k
		var kind: String = D.COMM_INFO[comms[n % comms.size()]]["f" if n % 2 == 0 else "m"]
		for age: int in [2 if n % 3 == 0 else 1, 0]:
			out.append([kind, n % VillageDress.count(kind, age), age])
	if e["id"] == "raya":   # (RayaNights.Act.suit: plain ones on the eve, good ones on the day)
		for set_: String in (["plain"] if tomorrow == e else ["good", "plain"]):
			for v in 3:
				for s: String in ["f", "m"]:
					out.append([D.COMM_INFO["melayu"][s], v, 1, "melayu_%s_%s" % [s, set_]])
	return out

func _plain(p: Part) -> void:
	if is_instance_valid(p.u.node):
		p.u.node.visible = true
		for s: String in SLOTS:
			Chars.set_item(p.u.node, s, "")
		Chars.set_seat(p.u.node, "")
	p.u.lift = 0.0
	p.items = {}
	p.dressed = false
	p.seat = ""
	p.next = []
	p.next_k = 0
	p.off = 0.0
	p.inside = false
	p.own_time = false
	p.walk = "walk"
	p.speed = 1.15
	p.face = 99.0

func let_go(p: Part) -> void:
	_plain(p)
	var u := p.u
	if p.extra != "":
		p.again = 6.0
		p.anim = "idle"
		p.mode = AT
		pool.append(p)
		return
	u.director = null
	if u.gone:
		return
	u.anim = "idle"
	u.speed = D.WALK
	if u.ill <= 0.0:
		u.state = "idle"
		u.timer = randf_range(0.0, 2.0)
	u.path = PackedVector2Array()
	u.pi = 0

func _extras(dt: float) -> void:
	for k in range(pool.size() - 1, -1, -1):
		var p := pool[k]
		p.again -= dt
		p.u.lift = events.slope(p.u.pos)
		_part(p, dt)
		if p.again <= 0.0:
			pool.remove_at(k)
			var hs := homes([p.u.comm])
			send(p, g.door(hs[_serial % hs.size()]) if not hs.is_empty() else _heart(), null)
			leaving.append(p)
	for k in range(leaving.size() - 1, -1, -1):
		var p := leaving[k]
		p.u.lift = events.slope(p.u.pos)   # (from the graves of a burial ground on a slope they walk down it)
		_part(p, dt)
		if p.mode == AT:
			leaving.remove_at(k)
			p.u.node.queue_free()

## Set somebody walking to a spot; `v` is the venue it belongs to (they come in by its door).
func send(p: Part, dest: Vector2, v: Venue) -> void:
	var u := p.u
	p.goal = dest
	p.mode = GO
	p.dressed = false
	u.path = PackedVector2Array()
	u.pi = 0
	var from := u.pos
	var a := Vector2i(floori(from.x), floori(from.y))
	var into: Game.Bld = v.b if v != null else null
	var out := Pusara.leave(g, from, dest)
	if not out.is_empty():   # from among the graves: out by the gate
		u.path = out
		from = out[out.size() - 1]
		a = Vector2i(floori(from.x), floori(from.y))
	elif g.is_solid(a) and g.occ.get(a) != into:
		var o := g.door(g.occ[a])
		if from.distance_to(o) < 5.0:
			u.path.append(o)
			from = o
		a = Vector2i(floori(from.x), floori(from.y))
	var gate := dest
	var b := Vector2i(floori(dest.x), floori(dest.y))
	if g.is_solid(b) and into != null:
		if D.GRAVES.has(into.id) and events != null and Pusara.send(self, p, v, from, events.in_ground(v)):
			return   # (a burial ground: in by the gate, and along the grass between the graves)
		if g.occ.get(a) == into:
			u.path.append(dest)
			return
		gate = v.at(clampf(_local(v, dest).x, minf(1.35, v.w * 0.5), maxf(v.w - 1.35, v.w * 0.5)), v.d + 0.4)
		if not free_at(gate):
			gate = g.door(into)
		b = Vector2i(floori(gate.x), floori(gate.y))
	var land := Rect2i(0, 0, Terrain.N, Terrain.N)   # (a harbour at the edge of the land has its door beyond it)
	if a != b and land.has_point(a) and land.has_point(b) and not g.grid.is_point_solid(b) and not g.grid.is_point_solid(a):
		var pts := g.grid.get_point_path(a, b)
		for k in range(1, pts.size() - 1):
			u.path.append(pts[k] + Vector2(randf_range(-0.2, 0.2), randf_range(-0.2, 0.2)))
	if Gorge.on and u.path.size() < 2 and land.has_point(a) and land.has_point(b) and Gorge.between(from, gate):   # (over the bridges all the same)
		var pts := Gorge.way(g.terrain, g.grid, a, b)
		for k in range(1, pts.size() - 1):
			u.path.append(pts[k])
	if gate != dest:
		u.path.append(gate + Vector2(randf_range(-0.15, 0.15), 0))
	u.path.append(dest)

func _local(v: Venue, p: Vector2) -> Vector2:
	var q := p - v.o - Vector2(v.w, v.d) * 0.5
	return Vector2(q.x * cos(v.rot) - q.y * sin(v.rot), q.x * sin(v.rot) + q.y * cos(v.rot)) + Vector2(v.w, v.d) * 0.5

## A cup is never put in the hand of someone whose community does not drink: a guest at such a feast claps along instead.
func fit(u: Agents.Unit, anim: String) -> String:
	return "clap" if anim.begins_with("tuak") and not D.COMM_INFO[u.comm]["tuak"] else anim

func _part(p: Part, dt: float) -> void:
	var u := p.u
	if u.gone or not is_instance_valid(u.node):   # (died this very step: _miss takes them out of the scene on the next)
		return
	u.at += dt
	if p.mode == GO:
		if u.pi >= u.path.size() and snap_for <= 0 and u.pos.distance_to(p.goal) > 0.35:
			# their way was taken from them (Agents.take, the first time somebody is called away from their day in
			# the same step as the scene began): they set out again
			send(p, p.goal, (p.act as FestActs.Scene).v if p.act is FestActs.Scene else null)
		var far := u.pi < u.path.size() and u.path.size() - u.pi > 14
		u.speed = p.speed * (1.55 if far else 1.0)
		if snap_for > 0:
			u.pos = p.goal
			u.pi = u.path.size()
			p.mode = AT
		elif g.agents.step(u, dt):
			p.mode = AT
		if p.mode == AT:
			u.lift = p.lift
			if p.face < 90.0:
				u.node.rotation.y = p.face if snap_for > 0 else u.node.rotation.y
			if p.inside:
				u.node.visible = false
		else:
			u.anim = p.walk
			if far and p.walk == "walk" and p.extra == "kid":
				u.anim = "run"
	if p.mode != GO:
		if not p.dressed:
			p.dressed = true
			for s: String in p.items:
				Chars.set_item(u.node, s, p.items[s])
			Chars.set_seat(u.node, p.seat)
		if p.mode == AT:
			u.anim = fit(u, p.say if p.say != "" else p.anim)
			var face := p.turn if p.turn < 90.0 else p.face
			if face < 90.0:
				u.node.rotation.y = lerp_angle(u.node.rotation.y, face, minf(1.0, dt * 6.0))
			if not p.next.is_empty():
				p.next_t -= dt
				if p.next_t <= 0.0:
					p.next_k = (p.next_k + 1) % p.next.size()
					p.anim = p.next[p.next_k][0]
					p.next_t = float(p.next[p.next_k][1]) * randf_range(0.8, 1.2)
	if u.sl != u.lift:   # Agents eases a person up onto a floor in its own tick, which a festival's people are not in
		u.sl = u.lift if snap_for > 0 else move_toward(u.sl, u.lift, dt * 1.6)
	if not Agents.HEADLESS and u.node.visible:
		Chars.pose(u.node, u.anim, u.at if p.own_time or p.mode == GO else p.act.t + p.off if p.act != null else u.at)
	g.agents._place(u)

# ---------- things ----------

func prop(a: Act, mesh: Mesh, at: Vector2, ry := 0.0, lift := 0.0, shadow := true) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = mesh
	m.position = Vector3(at.x, g.terrain.walk_y(at.x, at.y) + lift, at.y)
	m.rotation.y = ry
	if not shadow or Prefs.low:
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(m)
	if a != null:
		a.props.append(m)
		Turf.spread(g.terrain, m, lift)
	return m

func _decorate(id: String) -> void:
	for n in _decor:
		n.queue_free()
	_decor.clear()
	_decor_of.clear()
	_decor_for = id
	if id == "":
		return
	var e := entry(id)
	var kind: String = e["decor"]
	if kind == "":
		return
	var list: Array[Game.Bld] = homes(e["comm"])
	list = list.slice(0, 6 if Prefs.low else 12)
	var at: Array[String] = ["balai"]
	if (e["comm"] as Array).size() == 1:
		at.append(FAITH[e["comm"][0]])
	else:
		at.append("istana")
	for k in at:
		var b := g.find(k)
		if b != null and not list.has(b):
			list.append(b)
	for b in list:
		if b.id != "balai" and b.id != "istana" and _built_up(b):
			continue   # stand: a neighbour's floor lies right before the steps
		if b.id == "rumah_panjang" and kind == "gawai":
			continue   # nothing tall before its gallery: the feast is held there (LongMat), and it hangs its own cloths out
		var piv := Node3D.new()
		piv.position = Vector3(b.i + b.w() * 0.5, 0, b.j + b.d() * 0.5)
		piv.rotation.y = b.rot
		var m := MeshInstance3D.new()
		m.mesh = ModelsStage.decor_mesh(kind, b.plan().x, 2.05 if b.id == "balai" else b.plan().y)   # tools; at the hall behind the dancers, not before them
		m.position = Vector3(-b.plan().x * 0.5, 0, -b.plan().y * 0.5)   # tools
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		piv.add_child(m)
		add_child(piv)
		_decor.append(piv)
		_decor_of.append([b, b.i, b.j, b.turn])

## Has a decorated building been pulled down, moved or turned? Its lamps must not stay behind on the empty ground.
func _decor_stale() -> bool:
	for e: Array in _decor_of:
		var b: Game.Bld = e[0]
		if g.occ.get(Vector2i(b.i, b.j)) != b or b.i != int(e[1]) or b.j != int(e[2]) or b.turn != int(e[3]):
			return true
	return false

## Does another building stand on the strip before a house where its lamps, arch and kolam go?
func _built_up(b: Game.Bld) -> bool:   # stand
	var pl := b.plan()
	for x: float in [0.3, pl.x * 0.5, pl.x - 0.3]:
		var t := Vector2i(g.agents._world(b, x, pl.y + 0.3).floor())
		if g.is_solid(t) and g.occ[t] != b:
			return true
	return false

func sound(n: String, at: Vector3, gain := 0.7) -> void:
	if main.sfx != null and main.sfx.has_sound(n):
		main.sfx.play_at(n, at, gain)
