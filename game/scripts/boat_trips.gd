class_name BoatTrips
extends Node3D
## The boatman's boat. At every Boat Landing lies a broad sampan with a boatman who stands at the stern and poles, and
## up to four people sit in it on a mat. With one landing it takes people out for a round along the shore or the river
## and back; with a second landing across the water it plies between the two (see Game._lay_ferry for the lane) and
## takes along whoever's way leads across, load and all. One of the boats painted at the pier is this boat: its place
## there is empty while it is out. On the rivers of Borneo it is a longboat: a low dugout with its ends drawn up,
## paddlers sitting in pairs who all dip on one beat, the passengers on a mat amidships two and two, and the steersman
## standing in the stern. It keeps the same hours and the same rules.
##
## Who goes for a ride is borrowed the way a festival borrows them (Agents.Unit.director): people off duty, families,
## couples, old people, children with a grown-up; never a worker on shift. Whoever's way leads across (Unit.ride) is
## not borrowed: they keep their errand and their load, wait no longer than WAIT_MOST, and pole their own sampan as
## ever if no boat is to be had by then.
##
## Where the boat goes is asked of Terrain.water_dist and of what stands in the water (see _clear), so every place and
## every turn of a pier has its own way. Nobody is out at night, in rain, a storm or a flood, or during a raid: the
## boat brings its people home first and then lies tied up, its lantern lit. Nothing of it is saved: after loading
## the boats lie at their piers and everybody is on land. Nothing happens in a short run of Cabaran, whose luck is
## not touched (the dice here are our own).
##
##   boats[]             one for each landing (Boat)
##   send(pier, who)     a party, now, whatever the hour (checks and pictures)
##   offer / begin / led the walker's own "Ride" (Walk)
##   card(boat)          who is aboard and where it is going, for the card of the boat

const SEATS := 4
const LAST_OUT := 0.505        # no boat leaves after this hour (DaySky.t): it is home before dark
const FIRST_OUT := 0.012       # ...nor before this one in the morning
const DARK := 0.56             # from then on it is night
const HOME_BY := 0.525         # ...and the light goes before that (DaySky.is_night): every boat is home by this hour
const PACE := 0.72             # tiles a second on a round: unhurried
const PACE_FERRY := D.WALK * D.BOAT_SPEED   # with somebody aboard whose way leads across: as fast as their own sampan would be
const PACE_HOME := 1.5         # when it has to be home
const OUT_MOST := 14.0         # tiles from the pier a round goes at most
const OUT_LEAST := 2.0         # ...and less than this to one hand is not worth the turn
const ROUND_LEAST := 5.0       # tiles of water there and back that make a round at all
const ROUND_SECS := 26.0       # under way for at least so long: where the water is small the boatman takes his time
const KEEL := 0.5              # so far from any bank the middle of the boat keeps (Terrain.water_dist)
const DEEP := 3.0              # where there is room, so far: clear of the surf on a beach
const WAIT_MOST := 20.0        # seconds somebody whose way leads across waits for the boat
const GATHER := 22.0           # seconds a boat waits for the rest of a party once somebody is there
const HOP := 0.55              # seconds of a step from the pier into the boat, or out
const REACH := 30.0            # tiles from where somebody is to the landing that are still a sensible walk
const WAY_MOST := 55.0         # ...and seconds on the paths
const AGAIN := 150.0           # seconds before the same person feels like another ride
const RIDES := 3               # ...and so many in a day
const GAP := Vector2(2.0, 9.0)     # seconds between two looks for a party
const JOY_EACH := 0.2          # happiness for each who had a ride, fading over a day like the other pleasures
const JOY_MAX := 1.5

## The landing in its own frame (Models._pangkalan): where the boat lies, where one steps in, where one waits.
const BERTH := Vector3(2.26, 0.0, 2.32)
const STEP_IN := Vector2(1.72, 2.32)
const FOOT := Vector2(1.0, 1.12)         # the foot of the pier
const HEAD := Vector3(1.0, 0.0, 3.36)    # where a boat from another landing lies, across the head of the pier
const HEAD_STEP := Vector2(1.0, 2.76)
const STAND := [Vector2(1.5, 1.62), Vector2(1.14, 1.86), Vector2(0.72, 1.6), Vector2(1.5, 2.02), Vector2(0.44, 1.94), Vector2(0.86, 2.22), Vector2(0.4, 2.4), Vector2(1.2, 1.46)]
const BENCH := [[Vector2(0.21, 0.34), Vector2(1, 0)], [Vector2(0.21, 0.68), Vector2(1, 0)], [Vector2(0.4, 0.2), Vector2(0, 1)], [Vector2(0.66, 0.2), Vector2(0, 1)]]   # [where, facing]
const BENCH_Y := 0.045         # (a seat 0.175 high under a figure that sits 0.13 high)
## The boat in its own frame: +z the bow. Where the four sit, bow first, and where the boatman stands.
const SIT := [Vector3(0.05, -0.035, 0.62), Vector3(-0.05, -0.035, 0.26), Vector3(0.05, -0.035, -0.1), Vector3(-0.05, -0.035, -0.46)]
const MAN := Vector3(0.0, -0.005, -0.86)
## The same in the longboat (ModelsBoats.longboat).
const LONG_SIT := [Vector3(0.13, -0.032, 0.28), Vector3(-0.13, -0.032, 0.17), Vector3(0.13, -0.032, -0.12), Vector3(-0.13, -0.032, -0.23)]
const LONG_MAN := Vector3(0.0, 0.0, -1.0)
const LONG_FLOATS := 0.026     # its floor above the water
const LONG_BERTH := 0.4       # it lies so much further out, clear of the bank with its stern
const LONG_TURN := 1.3         # ...and turns round on the spot only where the bank is so far away
const RIVERS := {   # where the longboats are, and who paddles them: [kind, variant], the bow pair first
	"rajang": [["iban", 3], ["iban", 4], ["iban", 4], ["iban", 3], ["iban", 3], ["iban", 4]],
	"niah": [["iban", 4], ["nelayan", 0], ["nelayan", 1], ["iban", 3], ["iban", 3], ["nelayan", 1]],
	"kinabatangan": [["kadazan", 4], ["kadazan", 0], ["kadazan", 2], ["kadazan", 4], ["kadazan", 4], ["kadazan", 1]],
}

## What is said over heads at the landing and in the boat (Says). [中文, English, Bahasa Melayu]
const WORDS := {
	"boat_go": [
		["走，坐船去！", "Come, let's take the boat!", "Jom naik perahu!"],
		["船还在吗？", "Is the boat still in?", "Perahu masih ada?"],
	],
	"boat_wait": [
		["船快回来了。", "The boat will be back soon.", "Sekejap lagi perahu balik."],
		["今天水很平。", "The water is calm today.", "Air tenang hari ini."],
	],
	"boat_ride": [
		["看，那边！", "Look, over there!", "Tengok sana!"],
		["风真凉快。", "What a lovely breeze.", "Nyamannya angin."],
		["水里有鱼！", "There are fish down there!", "Ada ikan di bawah!"],
		["从这里看，村子真美。", "How fine the kampung looks from here.", "Cantiknya kampung dari sini."],
	],
	"boat_kid": [
		["再划远一点！", "A little further, please!", "Jauh sikit lagi!"],
		["我摸到水了！", "I can touch the water!", "Saya dapat sentuh air!"],
	],
	"boat_home": [
		["谢谢船夫！", "Thank you, boatman!", "Terima kasih, pak!"],
		["明天再来坐。", "Let's ride again tomorrow.", "Esok kita naik lagi."],
	],
}
## The card of the boat and the walker's buttons.
const TEXT := {
	"name": ["渡口的船", "The landing boat", "Perahu pangkalan"],
	"name_long": ["长舟", "The longboat", "Perahu panjang"],
	"moor": ["系在码头，等人上船。", "Lies at the pier, waiting for people.", "Tertambat di pangkalan, menunggu orang."],
	"board": ["大家正在上船。", "People are getting in.", "Orang sedang naik."],
	"round": ["沿着岸边游一圈，再回码头。", "A round along the shore, and back to the pier.", "Bersiar menyusur tepi air, lalu balik ke pangkalan."],
	"cross": ["划往对岸的渡口。", "Bound for the landing across the water.", "Menuju pangkalan di seberang."],
	"home": ["正在回码头。", "On the way back to the pier.", "Dalam perjalanan balik ke pangkalan."],
	"land": ["大家正在上岸。", "People are stepping ashore.", "Orang sedang naik ke darat."],
	"night": ["夜里系在码头，船灯亮着。", "Tied up for the night, its lantern lit.", "Tertambat untuk malam, tanglungnya menyala."],
	"rain": ["下雨了，船系在码头。", "Tied up until the rain is over.", "Tertambat sehingga hujan reda."],
	"storm": ["风浪大，船系在码头。", "Tied up until the water is calm again.", "Tertambat sehingga air tenang semula."],
	"raid": ["有海盗，船不出去。", "Tied up while there is trouble about.", "Tertambat selagi ada bahaya."],
	"aboard": ["船上：", "Aboard: ", "Di dalam perahu: "],
	"nobody": ["船上只有船夫。", "Only the boatman is aboard.", "Hanya pendayung di dalam perahu."],
	"empty": ["船上没有人，船夫回家了。", "Nobody is aboard; the boatman has gone home.", "Tiada sesiapa di dalam perahu; pendayung sudah pulang."],
	"waiting": ["等船：%d 人", "Waiting: %d", "Menunggu: %d orang"],
	"man": ["船夫", "the boatman", "pendayung"],
	"act_ride": ["坐船", "Ride", "Naik perahu"],
	"act_ashore": ["上岸", "Step ashore", "Naik ke darat"],
	"told": ["坐好了，船夫带你游一圈。", "Sit back: the boatman takes you for a round.", "Duduk senang: pendayung membawa anda bersiar."],
	"told_cross": ["坐好了，船夫送你到对岸。", "Sit back: the boatman takes you across.", "Duduk senang: pendayung membawa anda ke seberang."],
}
## The motions that are ours alone.
const MINE := ["boat_gaze", "boat_trail"]

class Mem:
	var u: Agents.Unit
	var boat: Boat
	var st := "come"          # come, wait, to_step, hop_in, sit, hop_out, off, gone
	var t := 0.0
	var k := -1               # the seat in the boat
	var spot := -1            # the place on the pier (STAND), or 100 + the place on the bench
	var at := Vector2.ZERO    # ...where that is on the map
	var from := Vector3.ZERO  # a step in or out: from where
	var most := 40.0          # seconds they may take to come
	var cross := false        # their way leads across (Unit.ride): not borrowed, they keep their errand
	var to: Game.Bld          # ...to this landing
	var resume := 0           # ...and from there on with this point of their way
	var way := PackedVector2Array()   # ...as it was when they came to the pier: another one by now is taken up afresh
	var me := false           # the player's own villager (Walk)
	var pier: Game.Bld        # the landing they wait at
	var leave := false        # wants out at the next landing the boat touches
	var waited := 0.0         # seconds on the pier
	var act := ""             # what they do in the boat just now
	var act_t := 0.0
	var rode := 0.0           # seconds afloat
	var tempo := 1.0

class Boat:
	var pier: Game.Bld
	var node: Node3D
	var man: Node3D
	var rope: Node3D
	var wake: MeshInstance3D
	var trail: Array = []
	var long := false          # the slim longboat of the Borneo rivers
	var state := "moor"        # moor, board, out, turn, back, in, land
	var t := 0.0
	var pos := Vector2.ZERO
	var yaw := 0.0
	var vel := 0.0
	var berth := Vector2.ZERO
	var berth_yaw := 0.0
	var foot := Vector2.ZERO   # the foot of its pier, known also once that has been taken away
	var off := Vector2.ZERO    # the point off the pier where every way begins and ends
	var rounds: Array = []     # the rounds from this landing (PackedVector2Array each, from `off` outwards)
	var lanes := {}            # other landing (uid) -> the way to it over the lane (PackedVector2Array, `off` to its head)
	var legs: Array = []       # the ways of the present trip, one after the other, each gone out along and back
	var leg := 0
	var pace := 0.72
	var way := PackedVector2Array()   # the one it is on
	var s := 0.0               # ...and how far along it
	var far := 0.0             # its length
	var dest: Game.Bld         # a crossing: the landing it goes to (null: a round)
	var at_dest := false       # lying at the head of that landing
	var seats: Array = [null, null, null, null]
	var mem: Array = []        # everybody who has to do with it just now (Mem)
	var next := 4.0            # seconds until somebody is looked for again
	var gather := 0.0          # seconds since the first of a party stood at the pier
	var trip := 0
	var hurry := false
	var stuck := 0.0          # seconds it has waited for something in its way
	var planned := -1
	var trips := 0
	var crew: Array = []       # the paddlers of a longboat: [figure, 1 the left side or -1 the right, z of the thwart]
	var beat := 0.0            # ...and the clock of their stroke, the same for all of them
	var drops: Array = []      # where the blades went in: [point, when]
	var eye: VisibleOnScreenNotifier3D

var g: Game
var main: Node
var boats: Array = []          # Boat
var rng := RandomNumberGenerator.new()
var _sig_n := -1               # how many buildings there were when _sig_w was made
var _sig_w := 0
var stuck_most := 0.0          # for the check: the longest a boat had something in its way
var astray := 0                # for the check: people set ashore anywhere but on the pier they were bound for
var force := false             # checks and pictures: parties are sent by hand only (send)
var eager := false             # checks: everybody feels like it
var _slow := 0.0
var _joy := 0.0
var _went := {}                # pid -> [the day, rides that day, the clock at the last]
var _passed := {}              # instance id of somebody who went on by their own sampan -> until when they are left alone
var _clock := 0.0
var _sig := ""
var _hull: ArrayMesh
var _me: Mem
var _cross_t := 0.0
var note := ""                 # what the last look for a round came to (checks)
# what a check asks about afterwards
var busy := PackedFloat32Array()    # per hour of the day: seconds with somebody waiting, boarding or afloat
var hours := PackedFloat32Array()   # ...and seconds it was looked at
var rode := [0, 0, 0]               # children, grown-ups and old ones who had a ride
var crossed := 0                    # who was taken across
var waited_most := 0.0              # the longest anybody whose way led across waited
var own_way := 0                    # ...and how many of them went on by their own sampan
var shallow := 0.0                  # how far too near a bank a boat under way ever was (never above 0)
var on_shift := 0                   # workers on shift ever taken for a ride (never above 0)

static func open(game: Game) -> BoatTrips:
	var b := BoatTrips.new()
	b.name = "BoatTrips"
	b.g = game
	b.rng.seed = 51877
	b.busy.resize(24)
	b.hours.resize(24)
	game.add_child(b)
	Anim.register("boat_gaze", {"fn": _gaze, "len": 9.0, "face": "happy", "blend": 0.5})
	Anim.register("boat_trail", {"fn": _trailing, "len": 7.0, "face": "calm", "blend": 0.6})
	return b

func joy() -> float:
	return _joy

static func tx(key: String) -> String:
	return str((TEXT[key] as Array)[clampi(L.lang, 0, 2)])

## The sets of WORDS somebody speaks from just now ([] = they have nothing to do with a boat).
func words(u: Agents.Unit) -> Array:
	var m := of(u)
	if m == null or m.cross:
		return []
	match m.st:
		"come": return ["boat_go"]
		"wait", "to_step": return ["boat_wait"]
		"sit", "hop_in": return ["boat_kid", "boat_ride"] if u.age == 0 else ["boat_ride"]
	return ["boat_home"]

## Is this one in our hands on the way across (Unit.ride)? Asked by Agents every step, which then leaves them alone.
func carries(u: Agents.Unit) -> bool:
	var m := of(u)
	if m != null and m.cross:
		return true
	u.ride = null
	return false

func of(u: Agents.Unit) -> Mem:
	for bt: Boat in boats:
		for m: Mem in bt.mem:
			if m.u == u and m.st != "gone":
				return m
	return null

# ---------- the motions ----------

## Sitting in the boat and looking about: the head goes slowly from one bank to the other, a hand on the gunwale.
static func _gaze(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	var a := sin(t * TAU / 9.0 + float(r.seed % 7))
	var b := sin(t * TAU / 3.7 + float(r.seed % 5))
	p[Anim.J.CHEST] = Vector3(0.04, 0.22 * a, 0.03 * b)
	p[Anim.J.HEAD] = Vector3(-0.06 + 0.05 * b, 0.55 * a, 0)
	Anim.hand(p, Anim.R, Vector3(-0.15, 0.13, 0.05), Anim.ROOT, 0.3)
	Anim.hand(p, Anim.L, Vector3(0.07, 0.11, 0.12), Anim.ROOT, 0.2)
	if (r.seed & 1) == 1:
		Anim.mirror(p)

## Leaning over the side, a hand trailing in the water, the eyes on it.
static func _trailing(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	var dip := Anim.hill(r.ph, 0.05, 0.25, 0.8, 0.95)
	var sw := sin(t * 2.3)
	p[Anim.J.HIPR] = Vector3(0, 0, 0.1 * dip)
	p[Anim.J.CHEST] = Vector3(0.1 * dip, -0.2 * dip, 0.42 * dip)
	p[Anim.J.HEAD] = Vector3(0.3 * dip, -0.45 * dip, 0.1 * dip)
	Anim.reach(p, Anim.R, Vector3(-0.2, 0.035, 0.03 + 0.03 * sw), dip, Anim.ROOT, 0.2)
	Anim.hand(p, Anim.L, Vector3(0.06, 0.11, 0.12), Anim.ROOT, 0.2)
	if (r.seed & 1) == 1:
		Anim.mirror(p)

# ---------- when ----------

## Why no boat goes out just now ("" = they may).
func shut() -> String:
	if g.run != null:
		return "run"
	if g.haz != null and (g.haz.storm > 0.0 or g.haz.level > 0.0):
		return "storm"
	if g.sky.raining or g.sky.heavy or g.sky.rain_strength > 0.2:
		return "rain"
	if g.agents.has_foe():
		return "raid"
	if g.sky.is_night() or (g.sky.t >= DARK and g.sky.t < D.WAKE_AT):
		return "night"
	return ""

## May a boat leave the pier at this hour?
func hour_ok() -> bool:
	return g.sky.t >= FIRST_OUT and g.sky.t < LAST_OUT

func feast() -> bool:
	return g.fest != null and not g.fest.today.is_empty()

# ---------- the landing and the boat ----------

## A point of a landing's own frame, on the map.
static func at_pier(b: Game.Bld, p: Vector2) -> Vector2:
	var w := b.node.transform * Vector3(p.x, 0, p.y)
	return Vector2(w.x, w.z)

static func dir_pier(b: Game.Bld, d: Vector2) -> Vector2:
	var w := b.node.transform.basis * Vector3(d.x, 0, d.y)
	return Vector2(w.x, w.z).normalized()

static func _yaw(d: Vector2) -> float:
	return atan2(d.x, d.y)

static func _fwd(yaw: float) -> Vector2:
	return Vector2(sin(yaw), cos(yaw))

func water_y() -> float:
	return Terrain.WATER_Y if g.haz == null or g.haz.level <= 0.0 else g.haz.water_y()

func _mesh() -> ArrayMesh:
	if _hull != null:
		return _hull
	var b := MB.new()
	Models._w_boat(b, Color(0.22, 0.46, 0.5), Color(0.92, 0.84, 0.6), 1.62, 0.54)
	# the mat the passengers sit on, the boatman's boards at the stern, a lantern on a cane at the bow
	var mat := Color(0.82, 0.7, 0.42)
	b.box(0.32, 0.012, 1.4, 0, -0.03, 0.07, mat, MB.COL)
	for k in 7:
		b.box(0.32, 0.014, 0.02, 0, -0.029, -0.56 + k * 0.21, mat.darkened(0.18), MB.COL)
	b.box(0.28, 0.016, 0.26, 0, 0.0, -0.88, Models.WL, MB.WOOD)
	Models._w_bar(b, Vector3(0, 0.02, 0.96), Vector3(0, 0.38, 1.0), 0.008, Models.BAMBOO, 4, -1.0, MB.COL)
	Models._w_bar(b, Vector3(0, 0.38, 1.0), Vector3(0, 0.38, 1.07), 0.006, Models.BAMBOO, 4, -1.0, MB.COL)
	Models._w_lantern(b, 0.0, 0.38, 1.07, 0.03, Color(1.0, 0.72, 0.3))
	_hull = b.build()
	return _hull

## Where a passenger sits, and where the boatman stands, in the boat's own frame.
static func sit(bt: Boat, k: int) -> Vector3:
	return LONG_SIT[k] if bt.long else SIT[k]

## Who paddles where: the people of the river. (A weak phone: one pair less.)
func _man_longboat(bt: Boat) -> void:
	var who: Array = RIVERS[str(Terrain.site()["id"])]
	var rows: Array = ModelsBoats.PAIRS if not Prefs.low else [ModelsBoats.PAIRS[0], ModelsBoats.PAIRS[2]]
	for k in rows.size() * 2:
		var n := Chars.make(who[k][0], who[k][1])
		Chars.set_seed(n, 11 + bt.pier.uid + k)
		var side := 1.0 if k % 2 == 0 else -1.0
		var z := float(rows[k >> 1])
		Chars.set_cue(n, ModelsBoats.footing(z + side * ModelsBoats.PAIR_Z))
		add_child(n)
		bt.crew.append([n, side, z])
	bt.eye = VisibleOnScreenNotifier3D.new()
	bt.eye.aabb = AABB(Vector3(-0.7, -0.2, -1.6), Vector3(1.4, 1.1, 3.2))
	bt.node.add_child(bt.eye)

func _make(bt: Boat) -> void:
	bt.long = str(Terrain.site().get("id", "")) in RIVERS
	bt.node = Node3D.new()
	var hull := MeshInstance3D.new()
	hull.mesh = _mesh() if not bt.long else ModelsBoats.longboat()
	bt.node.add_child(hull)
	add_child(bt.node)
	bt.man = Chars.make("nelayan", 1 + (bt.pier.uid % 2 if not bt.long else 0))
	Chars.set_seed(bt.man, 3 + bt.pier.uid)
	add_child(bt.man)
	if bt.long:
		_man_longboat(bt)
	bt.wake = make_wake()
	add_child(bt.wake)
	_lay(bt)

static func make_wake() -> MeshInstance3D:
	var w := MeshInstance3D.new()
	w.mesh = ImmediateMesh.new()
	w.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.vertex_color_use_as_albedo = true
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.render_priority = 2
	w.material_override = m
	return w

## Puts a boat at its berth, as the landing stands now.
func _lay(bt: Boat) -> void:
	bt.foot = at_pier(bt.pier, FOOT)
	bt.berth = at_pier(bt.pier, Vector2(BERTH.x, BERTH.z + (LONG_BERTH if bt.long else 0.0)))
	var out := dir_pier(bt.pier, Vector2(0, 1))
	bt.berth_yaw = _yaw(out)
	bt.off = bt.berth + out * 1.9
	bt.pos = bt.berth
	bt.yaw = bt.berth_yaw
	bt.vel = 0.0
	bt.state = "moor"
	bt.t = 0.0
	bt.trail.clear()
	if is_instance_valid(bt.rope):
		bt.rope.queue_free()
	var b := MB.new()
	var post := bt.pier.node.transform * Vector3(1.89, 0.4, 2.52)
	var bow := Vector3(bt.berth.x, Terrain.WATER_Y + 0.1, bt.berth.y) + Vector3(out.x, 0, out.y) * (1.02 if not bt.long else 1.3)
	Models._w_rope(b, post, bow, 0.05)
	bt.rope = b.instance(false)
	add_child(bt.rope)

func _free(bt: Boat) -> void:
	for m: Mem in bt.mem.duplicate():
		_drop(m, false)
	for e: Array in bt.crew:
		if is_instance_valid(e[0]):
			(e[0] as Node).queue_free()
	bt.crew.clear()
	for n: Variant in [bt.node, bt.man, bt.rope, bt.wake]:
		if is_instance_valid(n):
			(n as Node).queue_free()

## The boats are those of the landings that stand: looked at whenever something was built or taken away.
func _sync() -> void:
	var sig := "%d:%d:%d" % [Terrain.site_id, g.blds.size(), g.terrain.get_instance_id()]
	for b in g.piers:
		sig += ":%d,%d,%d,%s" % [b.uid, b.i, b.j, "s" if g.works.is_site(b) else ""]
	if sig == _sig:
		return
	_sig = sig
	var keep: Array = []
	for b in g.piers:
		if g.works.is_site(b) or not is_instance_valid(b.node):
			continue
		var bt: Boat = null
		for o: Boat in boats:
			if o.pier == b:
				bt = o
		if bt == null:
			bt = Boat.new()
			bt.pier = b
			bt.next = rng.randf_range(2.0, 6.0)
			_make(bt)
		elif bt.state == "moor":
			_lay(bt)
		bt.planned = -1
		keep.append(bt)
	for o: Boat in boats:
		if not keep.has(o):
			_free(o)
	boats = keep

func boat_of(b: Game.Bld) -> Boat:
	for bt: Boat in boats:
		if bt.pier == b:
			return bt
	return null

# ---------- where a boat can go ----------

## What a boat keeps clear of, beside the banks: [point, radius]. Bridges, rocks and moored boats, the rapids and the
## fall, the jetties and the harbour with the way of its ships, where visitors bathe and row, and the player's sampan.
func _keep_off(bt: Boat) -> Array:
	var off: Array = []
	for b in g.blds:
		if b.id in Solid.ON_WATER and b != bt.pier:
			var r := b.cut if b.cut.has_area() else Rect2(b.i, b.j, b.w(), b.d())
			off.append([r.grow(1.0 if b.id == "pangkalan" else (1.5 if b.id == "jeti" else 2.2))])   # (a jetty with its boats, the harbour with its quay)
		elif b.id == "tepian":
			off.append([Vector2(b.i + b.w() * 0.5, b.j + b.d() * 0.5), 3.0])
	off.append_array(land_off(g.terrain))
	var pel := g.find("pelabuhan")
	if pel != null:   # the way a ship comes in by (Agents.ship_arrive), where she lies at anchor and the lighters row
		var to := Vector2(pel.i + 1.5, pel.j + 5.6)
		var from := Vector2(minf(to.x + 9.0, Terrain.N - 2.0), Terrain.SEA_Z + 3.6)
		for k in 9:
			off.append([from.lerp(to, k / 8.0), 2.2])
		if Lighters.room(g, pel):
			off.append([Rect2(pel.i - 2.2, pel.j + 4.0, 5.8, 8.0)])
			off.append([Rect2(pel.i, pel.j + 4.0, 11.0, 8.0)])
	if g.tours != null and not g.tours.route.is_empty():
		var rt: Dictionary = g.tours.route
		for key: String in ["gate", "boat"]:
			if rt.has(key):
				off.append([Tours._v(rt[key]), 2.4])
		for s: Dictionary in rt.get("stops", []):
			for a: Dictionary in s.get("acts", []):
				if a.has("to"):
					off.append([Tours._v(a["to"]), 1.2])
				if a.has("boat") and (a.get("lap", []) as Array).size() > 2:
					continue   # (a journey by boat down a river: the two boats give way to each other, _blocked)
				for q: Array in a.get("lap", []):
					if q.size() == 2:
						off.append([Tours._v(q), 1.3])
	var w: Object = main.get("walk") if main != null else null
	if w != null and w.get("boat") != null and (w.boat.pos as Vector2) != Vector2.INF:
		off.append([w.boat.pos, 1.2])
	return off

## What the land itself puts in a boat's way: bridges, rocks and stones, the rapids, the fall.
static func land_off(t: Terrain) -> Array:
	var off: Array = []
	for b: Vector2i in t.bridge:
		off.append([Vector2(b.x + 0.5, b.y + 0.5), 1.2])
	for s: Vector3 in t.snags:
		off.append([Vector2(s.x, s.y), s.z + 0.42])
	for s: Vector3 in t.stones:
		off.append([Vector2(s.x, s.y), s.z + 0.3])
	for r: Vector3 in Terrain.rapids():
		off.append([Vector2(r.x, r.y), 1.8])
	off.append([Terrain.fall_at(), 2.2])
	return off

## May the middle of a boat be here? `off`: _keep_off.
func _clear(p: Vector2, off: Array, keel := KEEL, slack := 0.0) -> bool:
	if p.x < 1.0 or p.y < 1.0 or p.x > Terrain.N - 1.0 or p.y > Terrain.N - 1.0:
		return false
	if Terrain.water_dist(p.x, p.y) > -keel:
		return false
	if g != null and g.occ.has(Vector2i(floori(p.x), floori(p.y))):
		return false
	for e: Array in off:
		if e.size() == 1:
			if (e[0] as Rect2).grow(-slack).has_point(p):
				return false
		elif p.distance_squared_to(e[0]) < (float(e[1]) - slack) * (float(e[1]) - slack):
			return false
	return true

## A number for all that stands in or over the water: while it is the same, the ways of the boats hold.
func _water_sig() -> int:
	if _sig_n != g.blds.size():
		_sig_n = g.blds.size()
		_sig_w = 17
		for b in g.blds:
			if b.id in Solid.ON_WATER or b.id == "tepian":
				_sig_w = (_sig_w * 31 + b.i * 97 + b.j * 7 + b.id.hash()) & 0xFFFFFFF
	return _sig_w * 64 + g.terrain.bridge.size() % 64

## The ways of a boat: its rounds, and the lane to every landing it can get to.
func _plan(bt: Boat) -> void:
	bt.planned = _water_sig()
	bt.rounds.clear()
	bt.lanes.clear()
	var off := _keep_off(bt)
	_plan_lanes(bt, off)
	if bt.lanes.is_empty():
		_plan_rounds(bt, off)

## The rounds: over a grid of half tiles, the cheapest ways outwards from the pier that keep to the middle of a
## river and beyond the surf of a beach; the longest of them to either hand is a round.
func _plan_rounds(bt: Boat, off: Array) -> void:
	if bt.long:   # with its paddles out it needs more room beside rocks and all else; where there is none, it goes slowly past
		var wide: Array = []
		for e: Array in off:
			wide.append(e if e.size() == 1 else [e[0], float(e[1]) + 0.3])
		_rounds(bt, wide)
		if not bt.rounds.is_empty():
			return
	_rounds(bt, off)

func _rounds(bt: Boat, off: Array) -> void:
	const H := 2
	var n := Terrain.N * H
	var out := _fwd(bt.berth_yaw)
	var start := Vector2i(-1, -1)
	var open_most := 0.0
	for k in 11:   # the most open water straight off the pier: the middle of a narrow river, well clear of the pier at sea
		var p := bt.berth + out * (0.5 + 0.25 * k)
		var room := -Terrain.water_dist(p.x, p.y) - 0.12 * absf(0.25 * k - 1.4)
		if _clear(p, off, 0.35) and room > open_most:
			open_most = room
			start = Vector2i(floori(p.x * H), floori(p.y * H))
			bt.off = p
	note = "no open water off the pier"
	if start.x < 0:
		return
	var cost := {}
	var len := {}
	var from := {}
	var open: Array = [[0.0, start]]   # a heap: the cheapest on top
	cost[start] = 0.0
	len[start] = 0.0
	var toll := {}
	while not open.is_empty():
		var top: Array = _heap_pop(open)
		var cur: Vector2i = top[1]
		if float(top[0]) > float(cost[cur]) + 0.0001 or float(len[cur]) >= OUT_MOST:
			continue   # (found a cheaper way there since; far enough)
		for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1), Vector2i(1, 1), Vector2i(-1, 1), Vector2i(1, -1), Vector2i(-1, -1)]:
			var q := cur + d
			if q.x < 0 or q.y < 0 or q.x >= n or q.y >= n:
				continue
			var tq := _toll(q, toll, off)
			if tq < 0.0:
				continue
			if d.x != 0 and d.y != 0 and (_toll(cur + Vector2i(d.x, 0), toll, off) < 0.0 or _toll(cur + Vector2i(0, d.y), toll, off) < 0.0):
				continue   # (not across the corner of something)
			var step := (1.0 if d.x == 0 or d.y == 0 else 1.41421) / H
			var c := float(cost[cur]) + step * tq
			if not cost.has(q) or c < float(cost[q]) - 0.0001:
				_heap_push(open, [c, q])
				cost[q] = c
				len[q] = float(len[cur]) + step
				from[q] = cur
	note = "%d points of water reached" % cost.size()
	# the best end to either hand of the pier: far out, and in open water
	var best := [Vector2i(-1, -1), Vector2i(-1, -1)]
	var score := [-1e9, -1e9]
	for q: Vector2i in cost:
		var l: float = len[q]
		if l < OUT_LEAST - 0.5:
			continue
		var p := Vector2(q.x + 0.5, q.y + 0.5) / H
		var side := 0 if out.cross(p - bt.berth) >= 0.0 else 1
		var sc := l - 2.5 * (float(toll[q]) - 1.0) + 0.6 * p.distance_to(bt.berth)
		if sc > float(score[side]):
			score[side] = sc
			best[side] = q
	for side in 2:
		var q: Vector2i = best[side]
		if q.x < 0:
			continue
		var pts := PackedVector2Array()
		while q != start:
			pts.append(Vector2(q.x + 0.5, q.y + 0.5) / H)
			q = from[q]
		pts.append(bt.off)
		pts.reverse()
		pts = _smooth(pts, off)
		if bt.long:
			pts = _wide_end(pts)
		if _length(pts) >= OUT_LEAST:
			bt.rounds.append(pts)
	note += ", %d rounds" % bt.rounds.size()
	for r: PackedVector2Array in bt.rounds:
		note += " %.1f" % _length(r)

static func _heap_push(h: Array, e: Array) -> void:
	h.append(e)
	var k := h.size() - 1
	while k > 0:
		var up := (k - 1) >> 1
		if float(h[up][0]) <= float(e[0]):
			break
		h[k] = h[up]
		k = up
	h[k] = e

static func _heap_pop(h: Array) -> Array:
	var top: Array = h[0]
	var e: Array = h.pop_back()
	var n := h.size()
	if n > 0:
		var k := 0
		while true:
			var c := 2 * k + 1
			if c >= n:
				break
			if c + 1 < n and float(h[c + 1][0]) < float(h[c][0]):
				c += 1
			if float(h[c][0]) >= float(e[0]):
				break
			h[k] = h[c]
			k = c
		h[k] = e
	return top

## What a step onto a point of the half-tile grid costs: more the nearer a bank; under 0 where no boat may be.
func _toll(q: Vector2i, toll: Dictionary, off: Array) -> float:
	if not toll.has(q):
		var p := Vector2(q.x + 0.5, q.y + 0.5) / 2.0
		toll[q] = (1.0 + 5.0 * smoothstep(-DEEP, -KEEL, Terrain.water_dist(p.x, p.y))) if _clear(p, off) else -1.0
	return toll[q]

## The lanes: along the tiles the kampung's boats ply (Terrain.ferry), from this landing to each other one.
func _plan_lanes(bt: Boat, off: Array) -> void:
	if g.piers.size() < 2 or g.terrain.ferry.is_empty():
		return
	var ends := g._pier_tiles(bt.pier)
	if ends.is_empty():
		return
	var from := {}
	var open: Array = []
	for t: Vector2i in ends:
		from[t] = t
		open.append(t)
	var k := 0
	while k < open.size():
		var cur: Vector2i = open[k]
		k += 1
		for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1), Vector2i(1, 1), Vector2i(-1, 1), Vector2i(1, -1), Vector2i(-1, -1)]:
			var q := cur + d
			if from.has(q) or not g.terrain.ferry.has(q):
				continue
			if d.x != 0 and d.y != 0 and not (g.terrain.ferry.has(cur + Vector2i(d.x, 0)) or g.terrain.ferry.has(cur + Vector2i(0, d.y))):
				continue
			from[q] = cur
			open.append(q)
	for o in g.piers:
		if o == bt.pier or g.works.is_site(o) or not is_instance_valid(o.node):
			continue
		var head := at_pier(o, Vector2(HEAD.x, HEAD.z))
		var end := Vector2i(-1, -1)
		var bd := 1e9
		for t: Vector2i in g._pier_tiles(o):
			if from.has(t) and Vector2(t.x + 0.5, t.y + 0.5).distance_to(head) < bd:
				bd = Vector2(t.x + 0.5, t.y + 0.5).distance_to(head)
				end = t
		if end.x < 0:
			continue
		var pts := PackedVector2Array()
		var q := end
		while int(g.terrain.ferry.get(q, 0)) == 1 or (q == end and not ends.has(q)):
			if int(g.terrain.ferry.get(q, 0)) == 1:
				pts.append(Vector2(q.x + 0.5, q.y + 0.5))
			if from[q] == q:
				break
			q = from[q]
		pts.append(bt.berth + _fwd(bt.berth_yaw) * 1.9)
		pts.reverse()
		pts.append(head)
		pts = _smooth(pts, [], true)
		bt.lanes[o.uid] = pts

## Rounds off the corners of a way: each point a little towards its neighbours, as long as the way stays in clear water.
func _smooth(pts: PackedVector2Array, off: Array, lane := false) -> PackedVector2Array:
	var out := pts.duplicate()
	for pass_ in 4:
		for k in range(1, out.size() - 1):
			var p := out[k - 1] * 0.25 + out[k] * 0.5 + out[k + 1] * 0.25
			if lane:
				if Terrain.water_dist(p.x, p.y) < -0.3:
					out[k] = p
			elif _clear(p, off) and _clear((p + out[k - 1]) * 0.5, off) and _clear((p + out[k + 1]) * 0.5, off):
				out[k] = p
	return out

## A longboat turns at the end of its round: the way ends where there is the most room for that, as far out as may be.
static func _wide_end(pts: PackedVector2Array) -> PackedVector2Array:
	var l := _length(pts)
	var best := l
	var room := -99.0
	var s := l
	while s >= maxf(OUT_LEAST, l * 0.45):
		var p: Vector2 = _along(pts, s)[0]
		var w := -Terrain.water_dist(p.x, p.y)
		if w >= LONG_TURN:
			return _cut(pts, s)
		if w > room + 0.05:
			room = w
			best = s
		s -= 0.25
	return _cut(pts, best)

## The first `far` tiles of a way.
static func _cut(pts: PackedVector2Array, far: float) -> PackedVector2Array:
	var out := PackedVector2Array([pts[0]])
	var s := 0.0
	for k in range(1, pts.size()):
		var d := pts[k - 1].distance_to(pts[k])
		if s + d >= far:
			out.append(pts[k - 1].lerp(pts[k], (far - s) / maxf(d, 0.001)))
			break
		out.append(pts[k])
		s += d
	return out

static func _length(pts: PackedVector2Array) -> float:
	var l := 0.0
	for k in range(1, pts.size()):
		l += pts[k].distance_to(pts[k - 1])
	return l

## The point so far along a way, and the way it runs there.
static func _along(pts: PackedVector2Array, s: float) -> Array:
	var left := maxf(s, 0.0)
	for k in range(1, pts.size()):
		var d := pts[k].distance_to(pts[k - 1])
		if left <= d or k == pts.size() - 1:
			var f := clampf(left / maxf(d, 0.0001), 0.0, 1.0)
			return [pts[k - 1].lerp(pts[k], f), (pts[k] - pts[k - 1]).normalized()]
		left -= d
	return [pts[0], Vector2(0, 1)]

# ---------- the day ----------

func _process(dt: float) -> void:
	if main == null and g != null:
		main = g.get_parent()
	if g == null or g.loading or main == null or not main.get("playing"):
		return
	tick(minf(dt, 0.25))

## One step: called every picture (or by a check, with the clock in its own hand).
func tick(dt: float) -> void:
	_clock += dt
	_joy = maxf(0.0, _joy - JOY_MAX * dt / DaySky.DAY_LEN)
	_slow -= dt
	var why := shut()
	if _slow <= 0.0:
		_slow = 0.5
		_sync()
	var any := false
	_cross_t -= dt
	if _cross_t <= 0.0 and why == "" and boats.size() > 1:
		_cross_t = 0.2
		_crossers()
	for bt: Boat in boats:
		if not is_instance_valid(bt.pier.node) or not g.blds.has(bt.pier):
			_sig = ""
			continue
		if bt.dest != null and not is_instance_valid(bt.dest.node):   # the landing it was bound for has been taken away
			for m: Mem in bt.mem.duplicate():
				_drop(m, false)
			bt.dest = null
			bt.at_dest = false
			_lay(bt)
		_run(bt, dt, why)
		for m: Mem in bt.mem:   # (somebody on the pier, getting in or out, or in the boat; not those still on their way)
			any = any or m.st in ["wait", "to_step", "hop_in", "sit", "hop_out"]
	if why != "run":
		var h := clampi(int(g.sky.t * 24.0), 0, 23)
		hours[h] += dt
		if any:
			busy[h] += dt

## A boat's step.
func _run(bt: Boat, dt: float, why: String) -> void:
	bt.t += dt
	if why != "" and not bt.hurry and bt.state != "moor":
		bt.hurry = true
	if why != "" or (not hour_ok() and not force):
		for m: Mem in bt.mem.duplicate():   # whoever has not got in yet goes home, or on by their own sampan
			if m.st in ["come", "to_spot", "wait"] or (m.st == "to_step" and bt.state != "board"):
				_drop(m, false)
	match bt.state:
		"moor":
			bt.hurry = false
			bt.vel = 0.0
			if why == "" and (hour_ok() or force):
				_gather(bt, dt)
		"board":
			_board(bt, dt)
		"cast":
			_cast_off(bt, dt)
		"out", "back":
			_sail(bt, dt, why)
			if bt.state == "back" and why == "" and hour_ok() and not bt.hurry:
				var n := 0
				for m: Mem in bt.mem:
					n += int(m.pier == bt.pier and m.st in ["come", "to_spot", "wait"])
				_call(bt, dt, 0, n)
		"turn":
			_turn(bt, dt)
		"in":
			_come_in(bt, dt)
		"land":
			_land(bt, dt)
	_draw(bt, dt)
	for m: Mem in bt.mem.duplicate():
		_member(bt, m, dt)

## At the pier: who comes, who waits, and when it is time to get in.
func _gather(bt: Boat, dt: float) -> void:
	if bt.planned != _water_sig():
		_plan(bt)
	var here := 0
	var coming := 0
	var cross := false
	for m: Mem in bt.mem:
		if m.pier != bt.pier:
			continue
		if m.st == "wait":
			here += 1
			cross = cross or m.cross
		elif m.st == "come" or m.st == "to_spot":
			coming += 1
	if here > 0:
		bt.gather += dt
	else:
		bt.gather = 0.0
	if here > 0 and (coming == 0 or bt.gather > (GATHER if not cross else 3.0) or here >= SEATS):
		if _trip(bt):
			bt.state = "board"
			bt.t = 0.0
			bt.gather = 0.0
			return
		for m: Mem in bt.mem.duplicate():   # (no way out from here: everybody goes about their day)
			_drop(m, false)
	_call(bt, dt, here, coming)

## Now and then somebody who feels like a ride is asked to the landing: while the boat lies there, and already while it
## is on its way back, so that the next ones stand on the pier as it comes in.
func _call(bt: Boat, dt: float, here: int, coming: int) -> void:
	if force:
		return
	bt.next -= dt
	if bt.next <= 0.0:
		bt.next = rng.randf_range(GAP.x, GAP.y)
		if (bt.rounds.is_empty() and bt.lanes.is_empty()) or (HOME_BY - g.sky.t) * DaySky.DAY_LEN < 50.0:
			return
		var room := SEATS - here - coming
		if room >= 1 and (here == 0 or bt.gather < GATHER * 0.5):
			var who := _party(bt, room)
			for u: Agents.Unit in who:
				_join(bt, u)

## Chooses the way of the next trip. False if there is none.
func _trip(bt: Boat) -> bool:
	bt.dest = null
	bt.at_dest = false
	if not bt.lanes.is_empty():
		var ids: Array = bt.lanes.keys()
		var uid: int = ids[bt.trip % ids.size()]
		for m: Mem in bt.mem:
			if m.cross and m.pier == bt.pier and m.to != null and bt.lanes.has(m.to.uid):
				uid = m.to.uid
				break
		for o in g.piers:
			if o.uid == uid:
				bt.dest = o
		if bt.dest == null:
			return false
		bt.legs = [bt.lanes[uid]]
		bt.pace = PACE
	elif not bt.rounds.is_empty():
		var all := 0.0
		for r: PackedVector2Array in bt.rounds:
			all += 2.0 * _length(r)
		if all < ROUND_LEAST:
			return false
		if bt.rounds.size() > 1 and all <= 38.0:   # small water: first to one hand, then to the other
			bt.legs = [bt.rounds[bt.trip % 2], bt.rounds[(bt.trip + 1) % 2]]
		else:
			bt.legs = [bt.rounds[bt.trip % bt.rounds.size()]]
			all = 2.0 * _length(bt.legs[0])
		bt.pace = clampf(all / ROUND_SECS, 0.36, PACE)
		# towards dusk a shorter round, so that everybody is ashore before dark
		var left := (HOME_BY - g.sky.t) * DaySky.DAY_LEN - 26.0 - 5.0 * bt.legs.size()   # (getting in and out, casting off, turning)
		if g.sky.t < DARK and all / bt.pace > left:
			var reach := left * bt.pace * 0.5
			if reach < 2.0:
				return false
			bt.legs = [_cut(bt.legs[0], reach)]
	else:
		return false
	bt.trip += 1
	bt.leg = 0
	bt.way = bt.legs[0]
	bt.far = _length(bt.way)
	bt.s = 0.0
	return true

# ---------- who goes ----------

## Is this villager free to go for a ride just now?
func at_ease(u: Agents.Unit) -> bool:
	if u == null or u.gone or u.dead or u.led or u.director != null or u.held or u.ride != null or u.ill > 0.0 or u.lying or u.fighter or u.tipsy > 0 or u.home == null:
		return false
	if not is_instance_valid(u.node) or not u.node.visible or u.gr > 0.0 or u.rite != "" or u.mate != null or u.afloat or u.aboard or u.pack != "" or u.cargo != "" or u.loot > 0.0:
		return false
	if u.role == "kin":
		return u.state in ["idle", "go", "there", "play", "tag"] and (g.sky.t < Kin.CALL - 0.03 or g.sky.t > 0.9)
	if u.role != "villager":
		return false
	return g.agents._at_leisure(u) and u.visit == null and u.state in ["idle", "stroll"]

## Does this one feel like a ride now? Each person now and then, a few times a day at most; more on a feast day.
func _keen(u: Agents.Unit) -> bool:
	var w: Array = _went.get(u.pid, [-1, 0, -1e9])
	if int(w[0]) == g.day and (int(w[1]) >= RIDES or _clock - float(w[2]) < AGAIN):
		return false
	if eager:
		return true
	var share := 7 if u.age != 1 else 5
	if feast() or g.sky.t > 0.32:   # a feast day, the afternoon and the evening
		share += 2
	return posmod(hash(u.pid * 7919 + g.day * 104729 + int(_clock / AGAIN) * 31), 10) < share

func _mark(u: Agents.Unit) -> void:
	var w: Array = _went.get(u.pid, [-1, 0, -1e9])
	_went[u.pid] = [g.day, (int(w[1]) if int(w[0]) == g.day else 0) + 1, _clock]

## A small party for a boat: somebody who feels like it, and with them those of their house, a spouse, a friend.
## A child goes only with a grown-up.
func _party(bt: Boat, room: int) -> Array:
	var foot := at_pier(bt.pier, FOOT)
	var pool: Array = []
	for l: Array in [g.agents.kin, g.agents.folk]:
		for u: Agents.Unit in l:
			if at_ease(u) and u.pos.distance_to(foot) < REACH:
				pool.append(u)
	var keen: Array = []
	for u: Agents.Unit in pool:
		if _keen(u):
			keen.append(u)
	if keen.is_empty():
		return []
	var first: Agents.Unit = keen[rng.randi() % keen.size()]
	var t := g.path_time(first.pos, foot)
	if t > WAY_MOST:
		_mark(first)   # (they cannot get there: not asked again for a while)
		return []
	var who: Array = [first]
	var size := mini(room, 1 + int(rng.randf() < 0.8) + int(rng.randf() < 0.5) + int(rng.randf() < 0.35))
	var order: Array = []
	for u: Agents.Unit in pool:
		if u == first:
			continue
		var w: Array = _went.get(u.pid, [-1, 0, -1e9])
		if int(w[0]) == g.day and (int(w[1]) >= RIDES or _clock - float(w[2]) < AGAIN * 0.5):
			continue
		var s := u.pos.distance_to(first.pos) * 0.1
		if u.home == first.home:
			s -= 6.0 if (u.age == 0) != (first.age == 0) else 3.0
		if first.wed != 0 and u.pid == first.wed:
			s -= 8.0
		if u.age == first.age:
			s -= 0.5
		if u.home != first.home and u.pos.distance_to(first.pos) > 10.0:
			continue
		order.append([s + rng.randf() * 0.5, u])
	order.sort_custom(func(x: Array, y: Array) -> bool: return float(x[0]) < float(y[0]))
	if first.age == 0:   # a child: a grown-up comes along, or nobody goes
		var grown: Agents.Unit = null
		for e: Array in order:
			if (e[1] as Agents.Unit).age != 0:
				grown = e[1]
				break
		if grown == null or room < 2:
			return []
		who.append(grown)
		size = maxi(size, 2)
	for e: Array in order:
		if who.size() >= size:
			break
		if not who.has(e[1]):
			who.append(e[1])
	return who

## Sends people to a landing's boat now (checks and pictures), as far as they are free and there is room.
func send(pier: Game.Bld, who: Array) -> Boat:
	_sync()
	var bt := boat_of(pier)
	if bt == null or shut() != "":
		return bt
	for u: Agents.Unit in who:
		if u != null and u.director == null and not u.gone and u.ill <= 0.0 and is_instance_valid(u.node) and _room(bt) > 0:
			_join(bt, u)
	return bt

func _room(bt: Boat) -> int:
	var n := SEATS
	var homing := bt.state in ["back", "in", "land"] and not bt.at_dest   # (those in the boat get out at the pier)
	for m: Mem in bt.mem:
		if m.st != "gone" and m.st != "off" and m.st != "hop_out" and not (homing and m.st == "sit"):
			n -= 1
	return n

## Somebody sets out for the landing.
func _join(bt: Boat, u: Agents.Unit) -> Mem:
	var m := Mem.new()
	m.u = u
	m.boat = bt
	m.pier = bt.pier
	m.tempo = (u.node.get_meta(&"rig") as Anim.Rig).tempo if u.node.has_meta(&"rig") else 1.0
	if g.agents._at_leisure(u) == false and u.role == "villager":
		on_shift += 1
	u.director = self
	g.agents._held(u)   # (their seat free, out of the scene they were in)
	u.node.visible = true
	u.lift = 0.0
	u.state = "led"
	u.seat = ""
	u.hold = ""
	u.speed = D.WALK * (1.1 if u.age == 0 else (0.85 if u.age == 2 else 1.0))
	_mark(u)
	_spot(bt, m)
	g.agents.go(u, at_pier(bt.pier, FOOT), true)
	m.most = 16.0 + 1.6 * g.path_time(u.pos, at_pier(bt.pier, FOOT))
	bt.mem.append(m)
	return m

## A place to wait: the old on the bench of the shelter, the others on the boards of the pier.
func _spot(bt: Boat, m: Mem) -> void:
	var taken := {}
	for o: Boat in boats:
		for e: Mem in o.mem:
			if e.pier == m.pier and e != m:
				taken[e.spot] = true
	if m.pier != bt.pier:   # for a boat from the other landing: at the head of the pier
		for k in 3:
			if not taken.has(200 + k):
				m.spot = 200 + k
				m.at = at_pier(m.pier, Vector2(HEAD_STEP.x + [0.0, -0.4, 0.4][k], HEAD_STEP.y - [0.0, 0.3, 0.3][k]))
				return
	if m.u.age == 2 and not m.cross:
		for k in BENCH.size():
			if not taken.has(100 + k):
				m.spot = 100 + k
				m.at = at_pier(m.pier, BENCH[k][0])
				return
	for k in STAND.size():
		if not taken.has(k):
			m.spot = k
			m.at = at_pier(m.pier, STAND[k])
			return
	m.spot = 0
	m.at = at_pier(m.pier, STAND[0])

func _ours(m: Mem) -> bool:
	var u := m.u
	if m.st == "gone" or u == null or u.gone or u.dead or not is_instance_valid(u.node) or not is_instance_valid(m.pier.node):
		return false
	if m.me:
		return u.led
	if m.cross:
		return u.ride == self and u.director == null   # (called to a funeral or the like by now: not two at once)
	return u.director == self and u.ill <= 0.0

## Lets somebody go: home a little happier if they had their ride (`well`), or simply back into their day.
func _drop(m: Mem, well: bool) -> void:
	if m.st == "gone":
		return
	var bt := m.boat
	var was := m.st
	m.st = "gone"
	bt.mem.erase(m)
	if m.k >= 0 and bt.seats[m.k] == m:
		bt.seats[m.k] = null
	if _me == m:
		_me = null
	var u := m.u
	if u == null or not is_instance_valid(u.node):
		return
	if not m.me and ((m.cross and u.ride != self) or (not m.cross and u.director != self)):
		return   # (somebody else has them by now)
	var wet := u.aboard or (Terrain.water_dist(u.pos.x, u.pos.y) < 0.0 and g.agents.pier_at(u.pos) == null)
	if was != "come":
		Chars.set_seat(u.node, "")
		u.node.rotation.x = 0.0
		u.node.rotation.z = 0.0
		u.aboard = false
		u.seat = ""
		u.gy_till = -1.0
		u.fl_till = -1.0
		if wet:   # nobody is left on the water
			u.pos = _set_down(m.pier if m.pier != null else bt.pier, bt)
			u.lift = 0.0
			u.sl = 0.0
		elif g.agents.pier_at(u.pos) != null:
			_floor(u)
		else:
			u.lift = 0.0
	if m.me:
		if well and m.rode > 8.0:
			_joy = minf(JOY_MAX, _joy + JOY_EACH)
			if g.hayat != null:
				g.hayat.did(u, "sit")
		return
	if m.cross:
		u.ride = null
		u.worn = ""
		u.lift = 0.0   # (the pier bears them as any floor does, Agents._floor: with its height kept they went on through the air behind it)
		if not well:
			_passed[u.get_instance_id()] = _clock + 40.0
			if not wet and m.waited > 0.0:
				own_way += 1
		elif wet:   # (the boat was called home on the way: they are back where they got in, and go on by themselves)
			_passed[u.get_instance_id()] = _clock + 40.0
		return
	u.state = "idle"
	u.director = null   # (Agents._held puts them back into their day)
	if well and m.rode > 8.0:
		_joy = minf(JOY_MAX, _joy + JOY_EACH)
		rode[u.age] += 1
		if g.hayat != null:
			g.hayat.did(u, "sit")

## Where somebody off the water is set down: at the foot of the landing. Taken down meanwhile, or a new kampung begun with the boats out?
## Then on open ground where it was.
func _set_down(b: Game.Bld, bt: Boat) -> Vector2:
	return at_pier(b, FOOT) if is_instance_valid(b.node) else g.agents.clear_spot(bt.foot)

# ---------- whoever's way leads across ----------

func _pier_of(p: Vector2) -> Game.Bld:
	for b in g.piers:
		if b.cut.has_point(p):
			return b
	return null

## How soon a boat could take somebody from this landing to that one: seconds until it lies here (0: it does), or
## -1 if it will not.
func _due(bt: Boat, here: Game.Bld, to: Game.Bld) -> float:
	if bt.hurry or _room(bt) < 1:
		return -1.0
	if bt.pier == here and bt.lanes.has(to.uid):
		match bt.state:
			"moor": return 0.0
			"board": return 0.0 if not bt.at_dest and (bt.dest == to or bt.dest == null) else -1.0
			"back": return bt.s / PACE_FERRY + 6.0
			"in": return 5.0
		return -1.0
	if bt.pier == to and bt.dest == here:
		match bt.state:
			"out": return (bt.far - bt.s) / PACE_FERRY
			"land", "board": return 0.0 if bt.at_dest else -1.0
	return -1.0

## Looks, a few times a second, for people who are about to step from a pier onto the lane: if a boat lies there or is
## nearly in, they wait for it instead.
func _crossers() -> void:
	if g.terrain.ferry.is_empty():
		return
	for u: Agents.Unit in g.agents.folk:
		if u.ride != null or u.director != null or u.held or u.led or u.gone or u.dead or u.afloat or u.aboard or u.pi >= u.path.size() or u.ill > 0.0 or not u.node.visible:
			continue
		if u.state in ["enter", "exit", "sleep"] or float(_passed.get(u.get_instance_id(), 0.0)) > _clock:
			continue
		var here := _pier_of(u.pos)
		if here == null:
			continue
		# the way ahead: onto the lane within a few steps, and off it again at another landing
		var lane := -1
		for k in range(u.pi, mini(u.pi + 4, u.path.size())):
			var t := Vector2i(floori(u.path[k].x), floori(u.path[k].y))
			if int(g.terrain.ferry.get(t, 0)) == 1:
				lane = k
				break
		if lane < 0:
			continue
		var to: Game.Bld = null
		var resume := -1
		for k in range(lane, u.path.size()):
			var t := Vector2i(floori(u.path[k].x), floori(u.path[k].y))
			var f := int(g.terrain.ferry.get(t, 0))
			if f == 2:
				var o := _pier_of(u.path[k])
				if o != null and o != here:
					to = o
					resume = k
				break
			if f == 0:
				break
		if to == null:
			_passed[u.get_instance_id()] = _clock + 6.0
			continue
		var best: Boat = null
		var soon := 9.0   # (a boat that is further off than this is not waited for)
		for bt: Boat in boats:
			var d := _due(bt, here, to)
			if d >= 0.0 and d < soon:
				soon = d
				best = bt
		if best == null:
			_passed[u.get_instance_id()] = _clock + 30.0
			continue
		var m := Mem.new()
		m.u = u
		m.boat = best
		m.pier = here
		m.cross = true
		m.to = to
		m.resume = resume
		m.way = u.path.duplicate()
		m.st = "to_spot"
		m.tempo = 1.0
		u.ride = self
		u.vel = 0.0
		_spot(best, m)
		best.mem.append(m)

# ---------- the walker's own ride (Walk) ----------

## The boat the walker could get into here: one that lies at the landing they stand at, or is nearly in.
func _boat_for(w) -> Boat:
	var u: Agents.Unit = w.who
	if u == null or _me != null or shut() != "" or not (hour_ok() or force):
		return null
	for bt: Boat in boats:
		if u.pos.distance_to(at_pier(bt.pier, Vector2(1.0, 1.7))) > 2.2 or bt.hurry or _room(bt) < 1 or (bt.rounds.is_empty() and bt.lanes.is_empty()):
			continue
		if bt.state in ["moor", "board"] and not bt.at_dest:
			return bt
		if bt.state == "in" or (bt.state == "back" and bt.s / PACE < 14.0):
			return bt
	return null

## Is there a "Ride" for the walker just now?
func offer(w) -> bool:
	return _boat_for(w) != null

## The walker takes the boat: to the pier, in with the others, and round (or across and back).
func begin(w) -> void:
	var bt := _boat_for(w)
	if bt == null:
		return
	var u: Agents.Unit = w.who
	var m := Mem.new()
	m.u = u
	m.boat = bt
	m.pier = bt.pier
	m.me = true
	m.st = "to_spot"
	m.tempo = (u.node.get_meta(&"rig") as Anim.Rig).tempo if u.node.has_meta(&"rig") else 1.0
	_spot(bt, m)
	bt.mem.append(m)
	_me = m
	u.path = PackedVector2Array()
	u.pi = 0
	w.act = "ride"
	w.act_t = 0.0
	w.ui.toast(tx("told_cross" if not bt.lanes.is_empty() else "told"), 0)

## Every step while the walker has to do with the boat. The boat's own step moves and poses them.
func led(w, u: Agents.Unit, _dt: float) -> void:
	if _me == null or _me.u != u or _me.st == "gone":
		_me = null
		w.act = ""
		w.act_t = 0.0
		w._acts_key = "-"
		return
	if _me.st in ["to_spot", "wait"] and w.stick_moved() and w.act_t > 0.5:   # walked away from the pier
		_drop(_me, false)
		return
	u.vel = 0.6 if _me.st in ["to_spot", "to_step", "hop_in", "hop_out"] else 0.0

## "Step ashore": at a pier at once; out on the water the boatman turns for home and one steps out there.
## True if the walker is on their own feet again.
func rise(_w) -> bool:
	var m := _me
	if m == null or m.st == "gone":
		return true
	if m.st in ["to_spot", "wait", "to_step"]:
		_drop(m, false)
		return true
	m.leave = true
	var bt := m.boat
	bt.legs = bt.legs.slice(0, bt.leg + 1)
	if bt.state == "out" and bt.dest == null:   # round about
		bt.state = "turn"
		bt.t = 0.0
	elif bt.state == "board" and m.st == "sit":
		bt.state = "land"
		bt.t = 0.0
	return false

func riding() -> bool:
	return _me != null and _me.st != "gone"

## The boat under a point of the screen (for its card), or null.
func pick(sp: Vector2, rig: CamRig) -> Boat:
	var best: Boat = null
	var bd := clampf(rig.vp_size().y / rig.cam.size * 0.5, 24.0, 90.0)
	for bt: Boat in boats:
		var d := rig.screen_of(Vector3(bt.pos.x, 0.1, bt.pos.y)).distance_to(sp)
		if d < bd:
			bd = d
			best = bt
	return best

# ---------- one of the party ----------

func _floor(u: Agents.Unit) -> void:
	u.lift = 0.0
	u.lift = g.agents._floor_now(u)

## A step on foot straight towards a point of the pier. True once there.
func _walk(u: Agents.Unit, to: Vector2, dt: float, pace := 0.6) -> bool:
	var left := to - u.pos
	var far := left.length()
	if far < 0.03:
		u.vel = 0.0
		return true
	u.pos += left / far * minf(far, pace * dt)
	u.vel = pace
	u.anim = "walk"
	u.node.rotation.y = lerp_angle(u.node.rotation.y, _yaw(left), minf(1.0, dt * 9.0))
	_floor(u)
	return false

## Where on the pier one steps into the boat or out of it, for a seat: beside it at its own landing, at the head of
## the pier at the other one.
func _step_at(bt: Boat, k: int) -> Vector2:
	if bt.at_dest and bt.dest != null:
		return at_pier(bt.dest, HEAD_STEP)
	return at_pier(bt.pier, STEP_IN) + _fwd(bt.berth_yaw) * (sit(bt, k).z * 0.8 + (LONG_BERTH if bt.long else 0.0))

func _seat_at(bt: Boat, k: int) -> Vector3:
	return bt.node.transform * sit(bt, k)

func _member(bt: Boat, m: Mem, dt: float) -> void:
	if not _ours(m):
		_drop(m, false)
		return
	var u := m.u
	m.t += dt
	if not m.cross and not m.me:
		u.state = "led"
	match m.st:
		"come":
			u.anim = ("child_skip" if u.serial % 2 == 0 else "walk") if u.age == 0 else "walk"
			if g.agents.step(u, dt) or m.t > m.most:
				if u.pos.distance_to(at_pier(m.pier, FOOT)) > 2.5:   # never got there
					_drop(m, false)
					return
				m.st = "to_spot"
				m.t = 0.0
		"to_spot":
			m.waited += dt if m.cross else 0.0
			if _walk(u, m.at, dt, 0.6 if not m.cross else 0.85) or m.t > 12.0:
				m.st = "wait"
				m.t = 0.0
		"wait":
			u.vel = 0.0
			_floor(u)
			m.waited += dt
			if m.cross:
				waited_most = maxf(waited_most, m.waited)
				if m.waited > WAIT_MOST - 0.5:   # no boat: on by their own sampan, as ever
					_drop(m, false)
					return
			if m.spot >= 100 and m.spot < 200:
				var e: Array = BENCH[m.spot - 100]
				u.seat = "stool"
				u.lift = BENCH_Y
				u.anim = "sit_bench"
				u.node.rotation.y = lerp_angle(u.node.rotation.y, _yaw(dir_pier(bt.pier, e[1])), minf(1.0, dt * 6.0))
			else:
				u.anim = "wait" if int(m.t / 6.0 + u.serial) % 3 != 0 else ("talk" if bt.mem.size() > 1 else "look_up")
				u.node.rotation.y = lerp_angle(u.node.rotation.y, _yaw(bt.pos - u.pos), minf(1.0, dt * 3.0))
		"to_step":
			u.seat = ""
			if m.spot >= 100 and m.spot < 200:
				u.lift = 0.0
			m.waited += dt
			if _walk(u, _step_at(bt, m.k), dt, 0.7) or m.t > 10.0:
				m.st = "hop_in"
				m.t = 0.0
				m.from = Vector3(u.pos.x, g.agents.ground_y(u.pos) + u.sl, u.pos.y)
				u.aboard = true
				u.deck_y = m.from.y
		"hop_in":
			var f := clampf(m.t / HOP, 0.0, 1.0)
			var to := _seat_at(bt, m.k)
			var p := m.from.lerp(to, smoothstep(0.0, 1.0, f))
			u.pos = Vector2(p.x, p.z)
			u.deck_y = p.y + 0.07 * sin(f * PI)
			u.anim = "walk"
			u.vel = 0.3
			u.node.rotation.y = lerp_angle(u.node.rotation.y, _yaw(Vector2(to.x - m.from.x, to.z - m.from.z)), minf(1.0, dt * 9.0))
			if f >= 1.0:
				m.st = "sit"
				m.t = 0.0
				m.act_t = 0.0
		"sit":
			var w := _seat_at(bt, m.k)
			u.pos = Vector2(w.x, w.z)
			u.aboard = true
			u.deck_y = w.y
			u.vel = 0.0
			u.seat = "floor"
			u.node.rotation = Vector3(bt.node.rotation.x, lerp_angle(u.node.rotation.y, bt.yaw, minf(1.0, dt * 5.0)), bt.node.rotation.z)
			if bt.state in ["cast", "out", "turn", "back", "in"]:
				m.rode += dt
			_pastime(bt, m, dt)
		"hop_out":
			var f := clampf(m.t / HOP, 0.0, 1.0)
			var to3 := Vector3(m.at.x, m.from.y, m.at.y)
			var from := _seat_at(bt, m.k)
			var p := from.lerp(to3, smoothstep(0.0, 1.0, f))
			u.seat = ""
			u.pos = Vector2(p.x, p.z)
			u.deck_y = p.y + 0.07 * sin(f * PI)
			u.anim = "walk"
			u.vel = 0.3
			u.node.rotation = Vector3(0, lerp_angle(u.node.rotation.y, _yaw(m.at - Vector2(from.x, from.z)), minf(1.0, dt * 9.0)), 0)
			if f >= 1.0:
				u.aboard = false
				u.pos = m.at
				_floor(u)
				u.sl = u.lift
				if bt.seats[m.k] == m:
					bt.seats[m.k] = null
				if m.cross:
					_ashore(bt, m)
					return
				m.st = "off"
				m.t = 0.0
		"off":
			if m.me or _walk(u, at_pier(m.pier, FOOT), dt, 0.75) or m.t > 12.0:
				_drop(m, true)
				return
	if m.st == "gone":
		return
	if m.me:
		return
	u.at = m.t / m.tempo - dt if m.st in ["sit", "wait"] else u.at
	if m.cross:
		_show(m, dt)
	else:
		g.agents._animate(u, dt)

## What somebody does in the boat: looks about, points something out, trails a hand in the water, waves to the shore.
func _pastime(bt: Boat, m: Mem, dt: float) -> void:
	var u := m.u
	m.act_t -= dt
	if m.act_t <= 0.0:
		var afloat := bt.state in ["cast", "out", "turn", "back"]
		var l: Array = ["boat_gaze", "boat_gaze", "boat_trail", "point", "talk"] if afloat else ["boat_gaze", "talk", "idle"]
		if afloat and Terrain.water_dist(bt.pos.x, bt.pos.y) > -2.6:
			l.append("wave")   # (near the shore: to whoever stands there)
		if u.age == 0:
			l.append_array(["boat_trail", "point", "cheer"] if afloat else ["point"])
		if u.age == 2:
			l.append("boat_gaze")
		if m.cross:
			l = ["boat_gaze", "idle", "idle"]
		var pick: String = l[rng.randi() % l.size()]
		if pick == m.act and l.size() > 1:
			pick = l[(l.find(pick) + 1) % l.size()]
		m.act = pick
		m.act_t = rng.randf_range(4.5, 8.0) if pick != "wave" and pick != "cheer" else 3.2
		m.t = 0.0
	u.anim = m.act if m.act != "" else "idle"

# ---------- the trip ----------

## Getting in, one after the other: the boatman holds the boat to the pier and gives a hand.
func _board(bt: Boat, dt: float) -> void:
	var busy_ := false
	var next: Mem = null
	for m: Mem in bt.mem:
		if m.st == "to_step" or m.st == "hop_in":
			busy_ = true
		elif m.st == "wait" and next == null and m.pier == (bt.dest if bt.at_dest else bt.pier) and (not m.cross or bt.at_dest or m.to == bt.dest):
			next = m
	if not busy_ and next != null:
		var k := -1
		for q in SEATS:   # the bow first
			if bt.seats[q] == null:
				k = q
				break
		if k < 0:
			_drop(next, false)
		else:
			bt.seats[k] = next
			next.k = k
			next.st = "to_step"
			next.t = 0.0
		return
	if not busy_ and next == null and bt.t > 1.2:
		var n := 0
		for m: Mem in bt.mem:
			n += int(m.st == "sit")
		if n == 0 and not bt.at_dest:
			bt.state = "moor"
			return
		bt.state = "cast" if not bt.at_dest else "back"
		bt.t = 0.0
		bt.trips += int(not bt.at_dest)

## Off the pier: pushed clear with the pole, the bow swinging to where the way begins.
func _cast_off(bt: Boat, dt: float) -> void:
	const SPAN := 4.0
	var f := smoothstep(0.0, 1.0, clampf(bt.t / SPAN, 0.0, 1.0))
	bt.pos = bt.berth.lerp(bt.way[0], f)
	var d: Vector2 = _along(bt.way, 0.3)[1]
	bt.yaw = rotate_toward(bt.yaw, _yaw(d), dt * 0.9 * f)
	bt.vel = 0.5 * sin(f * PI) + 0.1
	if f >= 1.0:
		bt.state = "out"
		bt.t = 0.0

## Under way along the present way: out to its end, or back to the point off the pier.
func _sail(bt: Boat, dt: float, _why: String) -> void:
	var back := bt.state == "back"
	var pace := bt.pace
	for m: Mem in bt.mem:
		if m.cross and m.st == "sit":
			pace = PACE_FERRY
	if bt.dest != null:
		pace = maxf(pace, 0.95)
	if bt.hurry:
		pace = PACE_HOME
		if not back and bt.dest == null:   # round about at once
			bt.state = "turn"
			bt.t = 0.0
			return
	var left := bt.s if back else bt.far - bt.s
	var want := pace * (clampf(left / 0.9 + 0.25, 0.25, 1.0) if not (back and bt.leg + 1 < bt.legs.size()) else 1.0)
	# Something in the way: wait for it. But two boats that wait for each other would lie there for good, so after
	# a few seconds (not the same for both) a boat goes on, slowly, and they pass side by side.
	if _blocked(bt):
		bt.stuck += dt
		stuck_most = maxf(stuck_most, bt.stuck)
		want = 0.0 if bt.stuck < 4.0 + 3.0 * (bt.pier.uid % 3) else minf(want, 0.45)
	else:
		bt.stuck = maxf(0.0, bt.stuck - dt * 4.0)
	bt.vel = move_toward(bt.vel, want, dt * 0.9)
	bt.s = clampf(bt.s + (-bt.vel if back else bt.vel) * dt, 0.0, bt.far)
	var e := _along(bt.way, bt.s)
	var dir: Vector2 = e[1] * (-1.0 if back else 1.0)
	var side := Vector2(-dir.y, dir.x) * ((0.24 if not bt.long else 0.55) if bt.dest != null else 0.0) * smoothstep(0.0, 1.5, minf(bt.s, bt.far - bt.s))   # (two boats on one lane pass each other)
	if bt.long and side != Vector2.ZERO:   # (with paddles out on both sides they need more room: as much as the water gives)
		var q := (e[0] as Vector2) - side
		side *= clampf(remap(Terrain.water_dist(q.x, q.y), -0.35, -0.75, 0.4, 1.0), 0.4, 1.0)
	bt.pos = (e[0] as Vector2) - side
	bt.yaw = lerp_angle(bt.yaw, _yaw(dir), minf(1.0, dt * 1.6))
	shallow = maxf(shallow, Terrain.water_dist(bt.pos.x, bt.pos.y) + 0.3)
	if back and bt.s <= 0.02 and bt.leg + 1 < bt.legs.size() and not bt.hurry:   # on past the pier, to the other hand
		bt.leg += 1
		bt.way = bt.legs[bt.leg]
		bt.far = _length(bt.way)
		bt.s = 0.0
		bt.state = "out"
	elif back and bt.s <= 0.02:
		bt.state = "in"
		bt.t = 0.0
		bt.vel = 0.0
	elif not back and bt.s >= bt.far - 0.02:
		bt.vel = 0.0
		bt.t = 0.0
		if bt.dest != null:
			bt.at_dest = true
			bt.state = "land"
		else:
			bt.state = "turn"

## Is something in the way just ahead: another boat of ours, or the sampan the player steers?
func _blocked(bt: Boat) -> bool:
	var ahead := bt.pos + _fwd(bt.yaw) * (1.1 if not bt.long else 1.8)
	for o: Boat in boats:
		if o != bt and o.state != "moor" and o.pos.distance_to(ahead) < 0.8 and (o.vel < 0.05 or o.pier.uid < bt.pier.uid):
			return true
	var w: Object = main.get("walk") if main != null else null
	if w != null and w.get("boat") != null and w.boat.on and (w.boat.pos as Vector2).distance_to(ahead) < 0.9:
		return true
	if g.tours != null:
		for p: Tours.Party in g.tours.parties:
			for q: Tours.Guest in p.guests:
				if q.wet and q.u != null and q.u.pos.distance_to(ahead) < 0.8:
					return true
	return false

## Round about on the spot at the far end of a round, the pole on the bed of the water.
func _turn(bt: Boat, dt: float) -> void:
	var e := _along(bt.way, bt.s)
	var want := _yaw(-(e[1] as Vector2))
	bt.vel = move_toward(bt.vel, 0.0, dt)
	bt.yaw = rotate_toward(bt.yaw, want, dt * (0.75 if not bt.hurry else 1.6))
	if absf(angle_difference(bt.yaw, want)) < 0.05:
		bt.state = "back"
		bt.t = 0.0

## The last stretch: swinging round off the pier and alongside, the bow to the open water again.
func _come_in(bt: Boat, dt: float) -> void:
	var from: Vector2 = bt.way[0]
	var span := 5.0 if not bt.hurry else 2.6
	var f := smoothstep(0.0, 1.0, clampf(bt.t / span, 0.0, 1.0))
	bt.pos = from.lerp(bt.berth, f)
	bt.yaw = rotate_toward(bt.yaw, bt.berth_yaw, dt * 3.4 / span * maxf(1.0, absf(angle_difference(bt.yaw, bt.berth_yaw))))
	bt.vel = 0.3 * (1.0 - f)
	if f >= 1.0:
		bt.yaw = bt.berth_yaw
		bt.vel = 0.0
		bt.state = "land"
		bt.at_dest = false
		bt.t = 0.0

## Stepping ashore, one after the other. At the other landing only those get out whose way leads there, and whoever
## waits there for the way back gets in.
func _land(bt: Boat, dt: float) -> void:
	var busy_ := false
	var next: Mem = null
	for m: Mem in bt.mem:
		if m.st == "hop_out":
			busy_ = true
		elif m.st == "sit" and next == null and (not bt.at_dest or m.leave or (m.cross and m.to == bt.dest)):
			next = m
	if next != null and not busy_ and bt.t > 0.7:
		next.at = _step_at(bt, next.k)
		next.pier = bt.pier if not bt.at_dest else bt.dest
		var keep := next.u.pos
		next.u.pos = next.at
		_floor(next.u)
		next.from = Vector3(0, g.agents.ground_y(next.at) + next.u.lift, 0)
		next.u.pos = keep
		next.st = "hop_out"
		next.t = 0.0
		bt.t = 0.0
		return
	if next == null and not busy_ and bt.t > 0.8:
		bt.t = 0.0
		if bt.at_dest:
			bt.state = "board"   # (whoever waits here for the other bank; then back)
		else:
			bt.state = "moor"
			bt.dest = null
			bt.next = rng.randf_range(GAP.x, GAP.y)

## Somebody whose way led across stands on the other bank: on with their errand.
func _ashore(_bt: Boat, m: Mem) -> void:
	crossed += 1
	var u := m.u
	astray += int(_pier_of(u.pos) != m.to)
	_drop(m, true)
	if u.path != m.way:   # (given another errand on the way over, or fallen ill: from here, not from out on the water)
		if u.pi < u.path.size():
			g.agents.go(u, u.path[u.path.size() - 1])
	elif m.resume > 0 and m.resume < u.path.size():
		u.pi = m.resume

# ---------- as it is seen ----------

func _draw(bt: Boat, dt: float) -> void:
	var afloat := bt.state in ["cast", "out", "turn", "back", "in"]
	var still := Transform3D(Basis(Vector3.UP, bt.yaw), Vector3(bt.pos.x, water_y() + (LONG_FLOATS if bt.long else -0.012), bt.pos.y))
	var lie := Terrain.moored_pose(_clock * (0.8 if afloat else 1.0) + bt.pier.uid, still)
	var load := 0
	for m: Mem in bt.mem:
		load += int(m.st == "sit")
	var roll := 0.02 * sin(_clock * 1.9 + bt.pier.uid) * (1.0 + 0.3 * load) + (0.05 * sin(bt.t * 6.0) * exp(-bt.t * 1.4) if bt.state in ["board", "land"] else 0.0)
	bt.node.transform = Transform3D(lie.basis * Basis(Vector3.BACK, roll), Vector3(bt.pos.x, lie.origin.y - 0.006 * load, bt.pos.y))
	bt.rope.visible = bt.state in ["moor", "board"] and not bt.at_dest
	# the boatman: at the stern with the pole; a hand for whoever gets in or out
	var w := bt.node.transform * (MAN if not bt.long else LONG_MAN)
	bt.man.position = w
	var helping := false
	for m: Mem in bt.mem:
		helping = helping or m.st in ["hop_in", "hop_out"] or (m.st == "to_step" and m.t > 0.3)
	var side := _yaw(at_pier(bt.pier, STEP_IN) - bt.berth) if not bt.at_dest else bt.yaw + PI * 0.5
	bt.man.rotation.y = lerp_angle(bt.man.rotation.y, side if helping else bt.yaw, minf(1.0, dt * 5.0))
	var anim := "idle"
	if helping:
		anim = "help_aboard"
	elif bt.long:
		anim = "long_steer" if afloat else "idle"
	elif afloat:
		anim = "pole_boat"
	# at night the boat lies alone under its lantern: the boatman has gone home
	bt.man.visible = not (bt.state == "moor" and bt.mem.is_empty() and (g.sky.is_night() or (g.sky.t >= DARK and g.sky.t < D.WAKE_AT)))
	if bt.long:
		_paddlers(bt, dt, anim)
	else:
		Chars.set_item(bt.man, "r", "boat_pole")
		if not Agents.HEADLESS:
			Chars.pose(bt.man, anim, _clock)
	_foam(bt)

## How the paddles of one side go just now: 1 forward, -1 backing, 0 laid along the side.
static func stroke_of(bt: Boat, side: float) -> int:
	match bt.state:
		"out", "back": return 1 if bt.vel > 0.05 else 0
		"cast": return 1 if bt.t > 1.6 else 0        # (the boat is pushed off first)
		"in": return 1 if bt.t < 2.6 else 0          # (...and runs in by itself)
		"turn":
			var to: float = angle_difference(bt.yaw, _yaw(-(_along(bt.way, bt.s)[1] as Vector2)))
			return 1 if to * side < 0.0 else -1      # (to the left: the right side pulls, the left side backs)
	return 0

## The crew of a longboat, all on the clock of one stroke; and the rings on the water where the blades went in.
func _paddlers(bt: Boat, dt: float, man: String) -> void:
	var was := bt.beat
	bt.beat += dt * clampf(0.62 + bt.vel * 0.5, 0.72, 1.35)
	var up := posmod(roundi(bt.beat / AnimsBoats.STROKE), 4) == 0
	var strikes := floorf(bt.beat / AnimsBoats.STROKE - 0.1) > floorf(was / AnimsBoats.STROKE - 0.1)
	var seen := bt.eye.is_on_screen() or Lighters.watched
	var zoom: float = main.rig.zoom if main != null and main.get("rig") != null else 0.0
	var lod := 2 if zoom > 26.0 else (1 if zoom > 14.0 else 0)
	for e: Array in bt.crew:
		var n: Node3D = e[0]
		var side: float = e[1]
		var way := stroke_of(bt, side)
		n.visible = bt.man.visible
		if not n.visible:
			continue
		n.transform = bt.node.transform * Transform3D(Basis(), Vector3(side * ModelsBoats.PAIR_X, ModelsBoats.PADDLER_Y, float(e[2]) + side * ModelsBoats.PAIR_Z))
		if strikes and way != 0 and seen:
			bt.drops.append([bt.pos + Vector2(n.transform.basis.z.x, n.transform.basis.z.z) * (float(e[2]) + (0.2 if way > 0 else 0.0)) + Vector2(n.transform.basis.x.x, n.transform.basis.x.z) * side * 0.42, _clock])
		if not Agents.HEADLESS and seen:
			Chars.pose_lod(n, ("long_paddle_" if way > 0 else ("long_back_" if way < 0 else "long_rest_")) + ("l" if side > 0.0 else "r"), bt.beat if way != 0 else _clock, lod)
	if strikes and stroke_of(bt, 1.0) != 0 and g.agents.sfx != null:
		g.agents.sfx.play_at("oar", Vector3(bt.pos.x, 0.1, bt.pos.y), 0.55)
		if up:   # (now and then the paddles knock on the side of the boat, all together)
			g.agents.sfx.play_at("creak", Vector3(bt.pos.x, 0.1, bt.pos.y), 0.2)
	if not Agents.HEADLESS and seen and bt.man.visible:
		Chars.pose_lod(bt.man, man, _clock, lod)

## Two thin lines of foam that part behind the boat and fade (as behind the sampan the player steers).
func _foam(bt: Boat) -> void:
	var lasts := 1.9 if not Prefs.low else 1.2   # (a weak phone: a shorter wake of fewer pieces)
	var f := _fwd(bt.yaw)
	var stern := bt.pos - f * (0.6 if not bt.long else 1.25)
	if bt.vel > 0.25 and (bt.trail.is_empty() or (bt.trail[-1][0] as Vector2).distance_to(stern) > (0.13 if not Prefs.low else 0.24)):
		bt.trail.append([stern, Vector2(f.y, -f.x), _clock, clampf(bt.vel / 1.6, 0.25, 1.0)])
	while not bt.trail.is_empty() and _clock - float(bt.trail[0][2]) > lasts:
		bt.trail.pop_front()
	draw_foam(bt.wake.mesh as ImmediateMesh, bt.trail, bt.drops, _clock, lasts, water_y() + 0.018)

## Draws the wake of a boat, and the rings its paddles or oars left (the lighters at the Harbour have the same).
static func draw_foam(im: ImmediateMesh, trail: Array, drops: Array, clock: float, lasts: float, y: float) -> void:
	im.clear_surfaces()
	while not drops.is_empty() and clock - float(drops[0][1]) > 1.1:
		drops.pop_front()
	if not drops.is_empty():
		_rings(im, drops, clock, y)
	if trail.size() < 3:
		return
	for side: float in [-1.0, 1.0]:
		im.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
		for e: Array in trail:
			var old := (clock - float(e[2])) / lasts
			var o: Vector2 = (e[1] as Vector2) * side
			var p: Vector2 = e[0] + o * (0.12 + old * 0.36)
			var q := p + o * (0.05 + 0.09 * old)
			im.surface_set_color(Color(0.95, 0.98, 1.0, 0.8 * (1.0 - old) * float(e[3])))
			im.surface_add_vertex(Vector3(p.x, y, p.y))
			im.surface_add_vertex(Vector3(q.x, y, q.y))
		im.surface_end()

## The rings where the blades of the paddles went into the water: they widen and fade.
static func _rings(im: ImmediateMesh, drops: Array, clock: float, y: float) -> void:
	const SIDES := 9
	im.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	for e: Array in drops:
		var old := clampf((clock - float(e[1])) / 1.1, 0.0, 1.0)
		var c: Vector2 = e[0]
		var r0 := 0.02 + 0.1 * sqrt(old)
		var r1 := r0 + 0.028 * (1.0 - 0.5 * old)
		im.surface_set_color(Color(0.95, 0.98, 1.0, 0.7 * (1.0 - old)))
		for k in SIDES:
			var a := Vector2.from_angle(TAU * k / SIDES)
			var b := Vector2.from_angle(TAU * (k + 1) / SIDES)
			for q: Vector2 in [a * r0, a * r1, b * r1, a * r0, b * r1, b * r0]:
				im.surface_add_vertex(Vector3(c.x + q.x, y, c.y + q.y))
	im.surface_end()

## Somebody who is not borrowed (their way leads across): posed here, their load in their hands as it was.
func _show(m: Mem, dt: float) -> void:
	g.agents._animate(m.u, dt)
	Chars.set_seat(m.u.node, "floor" if m.st == "sit" else "")

# ---------- the card ----------

## What the boat is doing, and who is aboard: [title, line, names].
func card(bt: Boat) -> Array:
	var why := shut()
	var line := tx("moor")
	match bt.state:
		"moor": line = tx(why) if TEXT.has(why) else tx("moor")
		"board": line = tx("board")
		"cast", "out", "turn": line = tx("cross") if bt.dest != null else tx("round")
		"back", "in": line = tx("home")
		"land": line = tx("land")
	var names: Array = []
	var waiting := 0
	for m: Mem in bt.mem:
		if m.st in ["sit", "hop_in"]:
			names.append(g.agents.name_of(m.u))
		elif m.st in ["wait", "to_spot", "come", "to_step"]:
			waiting += 1
	var who := tx("aboard") + ", ".join(names) if not names.is_empty() else tx("nobody" if bt.man.visible else "empty")
	if waiting > 0:
		who += "\n" + tx("waiting") % waiting
	return [tx("name_long" if bt.long else "name"), line, who]

func clear() -> void:
	for bt: Boat in boats:
		_free(bt)
	boats.clear()
	_sig = ""
	_sig_n = -1
	_me = null
	_passed.clear()
