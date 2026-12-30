class_name Court
extends Node3D
## The Sultan in the kampung on his birthday, and the treat of walking as him for a while.
##
## On the day of the Sultan's Birthday (Festival "sultan"), from the hour its procession sets out until a little
## before dusk, the Sultan is in the kampung with three of his people: the bearer of the state umbrella a step
## behind him, two heralds before him with the spear of state and the betel box (figures: CourtFigs, movements:
## AnimsCourt). He walks in the procession from the Palace to the hall, stands in state where it ends, and goes
## home at dusk. A tap on him shows his card with one button: "Walk as the Sultan". Then the player walks him
## with the stick like a villager (Walk), only stately: slower, and he does none of a villager's work.
##
## Wherever he goes, people pay their respect, each in the manner of their own people, as he comes near, and rise
## when he has passed (the "wave": see _bows). Nobody bows twice in a short while, and whoever is far off goes on
## with their day. While walked he can give alms, bless a place of work and sit in state before the Palace or the
## hall. The numbers are the constants below.
##
## Not in a Cabaran run: there nothing of this exists, so its luck and its lines are those of before. In a
## kampung of one's own, as long as the player does not take him, this file draws no random number of the game.
## The save keeps the alms given today, the places blessed and that the first note was shown: Court.save.
## A walk as the Sultan is not kept: after loading he stands at his place again.

const DAY := "sultan"            # the feast (Festival.CAL)
const FROM := -0.03              # the hour the procession sets out (FestActs.plan)
const DUSK := 0.47               # he turns for home a little before the tools go down (D.WORK_END 0.5)
const SERIAL := 9000             # their numbers, well clear of everybody else's
const BACK := 2.75               # his place in the procession, behind its head
const ROOM := 1.3                # how much longer the procession is for him and his people
const PACE := 0.5                # tiles a second on his own way: unhurried
const STATELY := 0.5             # of a villager's pace when the player walks him (top: 0.6 tiles a second)
const OVER := 0.45               # the bearer walks this far behind: the canopy is then right over him
const AHEAD := 0.85              # the heralds walk this far before him ...
const ASIDE := 0.36              # ... and this far to either side
const TURN := 2.6                # how fast the retinue comes round when he turns (radians a second)

const NOTICE := 3.4              # people this near turn to him
const BOW := 2.0                 # and bow when he is this near
const HOLD_MIN := 1.2            # a bow is held at least this long,
const HOLD_MAX := 5.0            # at most this long, and until he has passed
const LOOK := 1.3                # seconds they look after him
const AGAIN := 75.0              # nobody bows again within this many seconds (nor before having been away from him)
const MOST := 14                 # so many at once (Saver: 8)
const SCAN := 0.2                # seconds between two looks round for people

const ALMS_GOLD := 2.0           # gold from the treasury for one gift (given all the same when it is empty)
const ALMS_JOY := 1.0            # happiness for the rest of the day for each gift
const ALMS_MAX := 5              # gifts a day, one to a person: so at most +5
const ALMS_NEAR := 1.3
const ALMS_REACH := 0.55         # and he steps up to them this near to give
const BLESS_NEAR := 0.9          # how near the edge of a building he must stand to bless it
const BLESS_MAX := 12            # pennants a day
const SEAT_NEAR := 2.2           # how near the door of the Palace or the hall the seat can be taken
const GUESTS := 6                # how many come to make their bow before the seat
const GUEST_FAR := 7.0           # from how far they come

## Every word of this treat: [Chinese, English, Malay]. The bubbles are the keys that begin with "say_".
const T := {
	"name": ["苏丹", "The Sultan", "Sultan"],
	"name_0": ["持矛侍从", "Herald with the spear of state", "Bentara tombak"],
	"name_1": ["捧槟榔盒的侍从", "Herald with the betel box", "Bentara tepak sirih"],
	"name_2": ["撑华盖的侍从", "Bearer of the state umbrella", "Pembawa payung ubur-ubur"],
	"do_march": ["随巡游队伍前行", "Walking in the procession", "Berarak bersama rakyat"],
	"do_post": ["驾临甘榜", "Visiting the kampung", "Berangkat melawat kampung"],
	"do_walk": ["在甘榜里走走", "Walking through the kampung", "Berjalan melihat kampung"],
	"do_seat": ["升座受礼", "Sitting in state", "Bersemayam"],
	"do_home": ["回宫", "Returning to the Palace", "Berangkat pulang ke Istana"],
	"do_attend": ["随侍苏丹", "Attending the Sultan", "Mengiringi Sultan"],
	"card": ["今天是苏丹华诞。日落之前，你可以扮作苏丹在甘榜里走一走。", "It is his birthday. Until dusk you may walk through the kampung as the Sultan.", "Hari ini hari keputeraan baginda. Sehingga senja, anda boleh berjalan di kampung sebagai Sultan."],
	"walk": ["扮作苏丹走走", "Walk as the Sultan", "Berjalan sebagai Sultan"],
	"down": ["回宫", "Step down", "Berangkat pulang"],
	"alms": ["赏赐", "Give alms", "Beri kurnia"],
	"bless": ["嘉勉", "Bless the work", "Restui kerja"],
	"seat": ["升座", "Take the seat", "Bersemayam"],
	"rise": ["起驾", "Rise", "Berangkat"],
	"note": ["苏丹今天驾临甘榜：点一点他。", "The Sultan is in the kampung: tap him.", "Sultan berangkat ke kampung: ketik baginda."],
	"dusk": ["日落了，苏丹回宫。", "Dusk: the Sultan returns to the Palace.", "Senja: Sultan berangkat pulang ke Istana."],
	"alms_all": ["今天的赏赐都发完了。", "Today's alms are all given.", "Kurnia hari ini sudah habis diberi."],
	"cal": ["这一天点一点苏丹，就能扮作他在甘榜里走走：所到之处，人人行礼。", "On the day, tap the Sultan to walk through the kampung as him: people bow as he passes.", "Pada hari itu, ketik Sultan untuk berjalan di kampung sebagai baginda: orang ramai menyembah apabila baginda lalu."],
	"say_melayu": ["Daulat Tuanku!", "Daulat Tuanku!", "Daulat Tuanku!"],
	"say_cina": ["恭祝苏丹千秋！", "Long life to the Sultan!", "Panjang umur, Tuanku!"],
	"say_india": ["愿苏丹安康长寿！", "Health and long life, Tuanku!", "Sihat dan panjang umur, Tuanku!"],
	"say_kadazan": ["欢迎苏丹到来！", "Welcome among us, Tuanku!", "Selamat datang, Tuanku!"],
	"say_iban": ["苏丹来了，我们真高兴！", "We are glad you have come, Tuanku!", "Kami gembira Tuanku datang!"],
	"say_kid": ["是苏丹！", "It's the Sultan!", "Itu Sultan!"],
	"say_kid2": ["好大的伞啊！", "What a big umbrella!", "Besarnya payung!"],
	"say_old": ["有生之年得见，真好。", "I have lived to see this day.", "Bertuah saya dapat melihat hari ini."],
	"say_guard": ["甘榜平安，苏丹。", "The kampung is safe, Tuanku.", "Kampung aman, Tuanku."],
	"say_alms": ["谢苏丹恩典！", "Thank you, Tuanku!", "Menjunjung kasih, Tuanku!"],
	"say_bless": ["苏丹来看我们干活啦！", "The Sultan has come to see our work!", "Tuanku datang melihat kerja kami!"],
	"say_seat": ["参见苏丹。", "Your servant, Tuanku.", "Ampun Tuanku."],
}

static func t(key: String) -> String:
	return str((T[key] as Array)[clampi(L.lang, 0, 2)])

## How fast somebody walks of what the stick asks for (Walk._drive).
static func pace(u: Agents.Unit) -> float:
	return STATELY if u.role == "sultan" else 1.0

## One person paying their respect.
class Bow:
	var u: Agents.Unit
	var rite := ""
	var phase := 0             # 0 has seen him and turned to him, 1 down, 2 rising, 3 looking after him
	var t := 0.0               # seconds in this phase
	var d := 0.0               # how far down (0..1)
	var awe := 0.0             # a child's wide eyes
	var emptied := false       # what was in the hands has been put down
	var said := false

## One of those who come before the seat.
class Guest:
	var u: Agents.Unit
	var spot := Vector2.ZERO
	var rite := ""
	var phase := 0             # 0 called, 1 on the way, 2 waiting, 3 bowing, 4 has bowed
	var t := 0.0
	var d := 0.0

var g: Game
var a: Agents
var walk: Walk                   # set by Walk.setup
var list: Array[Agents.Unit] = []   # the Sultan and his people while they are here (also in Agents._everyone)
var sultan: Agents.Unit
var bearer: Agents.Unit
var heralds: Array[Agents.Unit] = []
var state := ""                  # "" not here, "march" in the procession, "post" at his place, "walk" the player walks him, "leave" going in for the night
var march: FestActs.March        # the procession he walks in
var head := Vector2(0, 1)        # the way the retinue is turned (his own, eased)
var post := Vector2.ZERO         # where he stands in state ...
var post_face := Vector2(0, 1)   # ... and which way he looks there
var _route := PackedVector2Array()
var _ri := 0
var _moved := false              # he took a step this tick
var _snap := false               # everybody was put straight to their place this tick

var bows := {}                   # unit -> Bow
var met := {}                    # unit -> the clock time before which they do not bow again
var stay := {}                   # unit -> true: has bowed and has not been away from him since
var _scan := 0.0
var cheers: Array = []           # [unit, seconds left, rite]: people cheering or thanking, apart from the wave

var deed := ""                   # "" on foot, "alms", "bless", "seat"
var deed_t := 0.0
var deed_who: Agents.Unit
var deed_b: Game.Bld
var deed_at := Vector2.ZERO
var deed_d := 0.0                # how far down whoever is to have the alms still is, if they were just bowing
var seated := false
var seat_node: MeshInstance3D
var guests: Array[Guest] = []
var _all_t := 0.0

var day := -1                    # the day the alms and blessings below are of
var alms := {}                   # pid -> true: who has had alms today
var blessed := {}                # building -> its pennant
var told := false                # the first-time note has been shown
var _near_at := 0.0              # (the kampung's clock at which what is at hand is looked for again)
var _n_alms: Agents.Unit
var _n_bless: Game.Bld
var _n_seat: Game.Bld
var _say_at := 0.0
static var _mesh := {}

func setup(game: Game) -> void:
	g = game
	a = game.agents
	a._everyone.append(list)   # so that they are seen, tapped and given a shadow like everybody

# ---------- is he here ----------

## The Sultan is in the kampung just now (never in a Cabaran run).
func here() -> bool:
	if g.run != null or g.fest == null or str(g.fest.today.get("id", "")) != DAY or g.find("istana") == null:
		return false
	var h := g.fest.hour()
	return h >= FROM and h < DUSK

## Asked by the procession as it forms (FestActs.royal): does he walk in it?
func marches() -> bool:
	return g.run == null and g.find("istana") != null

func join(act: FestActs.March) -> void:
	march = act
	if state == "post":
		state = "march"

func is_sultan(u: Agents.Unit) -> bool:
	return u != null and u == sultan

## One of his: they have a card of their own.
func mine(u: Agents.Unit) -> bool:
	return u != null and list.has(u)

func can_take() -> bool:
	return sultan != null and state != "" and state != "leave" and here() and not a.has_foe()

func _out(b: Game.Bld) -> Vector2:
	var c := b.center()
	var d := g.door(b) - Vector2(c.x, c.z)
	return d.normalized() if d.length_squared() > 0.01 else Vector2(0, 1)

## The ground before the Palace door.
func _fore() -> Vector2:
	var ist := g.find("istana")
	var door := g.door(ist)
	var p := door + _out(ist) * 0.9
	return p if g.fest.free_at(p) else door

func _make(kind: String, variant: int, role: String, p: Vector2) -> Agents.Unit:
	var u := Agents.Unit.new()
	u.kind = kind
	u.role = role
	u.variant = variant
	u.pos = p
	u.serial = SERIAL + list.size()
	u.at = list.size() * 1.7
	u.speed = PACE
	var was := Anim._serial
	u.node = Chars.make(kind, variant, 1)
	Anim._serial = was   # (not counted: nobody else's gait changes because he has come)
	Chars.set_seed(u.node, u.serial)
	a.add_child(u.node)
	u.director = self
	a._place(u)
	list.append(u)
	return u

func _arrive() -> void:
	_new_day()
	var ist := g.find("istana")
	head = _out(ist)
	post = _fore()
	post_face = head
	sultan = _make("sultan", 0, "sultan", post)
	bearer = _make("bentara", 2, "istana", post - head * OVER)
	heralds = [_make("bentara", 0, "istana", post + head * AHEAD + Vector2(-head.y, head.x) * -ASIDE), _make("bentara", 1, "istana", post + head * AHEAD + Vector2(-head.y, head.x) * ASIDE)]
	for u in list:
		u.node.rotation.y = a.yaw(head)
	sultan.anim = "ry_stand"
	bearer.anim = "ry_payung"
	heralds[0].anim = "ry_herald"
	heralds[1].anim = "ry_tepak"
	state = "post"
	_route = PackedVector2Array()
	_ri = 0
	if march != null and not march.over and g.fest.acts.has(march):
		state = "march"
		_snap = true
	if not told:
		told = true
		g.toast.emit(t("note"), 0)

func _new_day() -> void:
	if day == g.day:
		return
	day = g.day
	alms.clear()
	met.clear()
	stay.clear()
	_unbless()

func _unbless() -> void:
	for b: Game.Bld in blessed:
		if is_instance_valid(blessed[b]):
			(blessed[b] as Node).queue_free()
	blessed.clear()

## They go in for the night.
func _depart() -> void:
	if walk != null and walk.who != null and list.has(walk.who):
		walk.close()
	_stop_deed()
	for rec: Bow in bows.values():
		_release(rec, false)
	for u in list:
		u.gone = true
		if is_instance_valid(u.node):
			u.node.queue_free()
	list.clear()
	sultan = null
	bearer = null
	heralds = []
	march = null
	state = ""

func clear() -> void:
	for e: Array in cheers:
		_calm(e[0], e[2])
	cheers.clear()
	if not list.is_empty():
		_depart()
	bows.clear()
	met.clear()
	stay.clear()
	alms.clear()
	_unbless()
	day = -1
	told = false
	march = null
	state = ""
	_near_at = 0.0

func save() -> Dictionary:
	var where: Array = []
	for b: Game.Bld in blessed:
		if g.blds.has(b):
			where.append(g.blds.find(b))
	return {"told": told, "day": day, "alms": alms.keys(), "bless": where}

func load_from(d: Variant) -> void:
	clear()
	if not d is Dictionary:
		return
	told = bool(d.get("told", false))
	day = int(d.get("day", -1))
	var l: Variant = d.get("alms")
	if l is Array:
		for pid: Variant in l:
			if typeof(pid) in [TYPE_INT, TYPE_FLOAT] and alms.size() < ALMS_MAX:
				alms[int(pid)] = true
	l = d.get("bless")
	if l is Array and day == g.day and g.run == null:
		for k: Variant in l:
			if typeof(k) in [TYPE_INT, TYPE_FLOAT] and int(k) >= 0 and int(k) < g.blds.size() and blessed.size() < BLESS_MAX:
				_pennant(g.blds[int(k)])

## What the alms of today add to everybody's happiness.
func joy() -> float:
	return ALMS_JOY * alms.size() if day == g.day and g.run == null else 0.0

# ---------- every step ----------

func tick(dt: float) -> void:
	if g.run != null:
		return
	if not blessed.is_empty() and (g.day != day or g.fest.hour() >= D.WORK_END):
		_unbless()   # the pennants come down at dusk
	var on := here()
	if list.is_empty():
		if not on or a.has_foe():
			return
		_arrive()
	_moved = false
	if state == "walk" and (walk == null or walk.who != sultan or walk.mode != "walk"):
		let_go()
	if (not on or a.has_foe()) and state != "leave":
		if state == "walk":
			walk.ui.toast(t("dusk"), 0)
			walk.leave()
		state = "leave"
		march = null
		_way_to(g.door(g.find("istana")) if g.find("istana") != null else sultan.pos)
	match state:
		"march": _in_march(dt)
		"post": _at_post(dt)
		"walk": _led(dt)
		"leave":
			if _on_way(dt):
				_depart()
				return
	_attend(dt)
	_bows(dt)
	_cheering(dt)
	for u in list:
		a._animate(u, dt)
	_snap = false

## One step towards a point. True: there.
func _walk_to(u: Agents.Unit, to: Vector2, dt: float, top: float) -> bool:
	var d := to - u.pos
	var dist := d.length()
	if dist < 0.02:
		return true
	var mv := minf(dist, top * dt)
	u.pos += d / dist * mv
	if dist > 0.06:
		a._face(u, d, dt)
	return dist - mv < 0.02

## A way for him by the lanes, as the processions find theirs (no dice in it).
func _way_to(to: Vector2) -> void:
	_route = g.fest.route([sultan.pos, to]) if sultan.pos.distance_to(to) > 0.3 else PackedVector2Array([to])
	if _route.is_empty() or _route[_route.size() - 1].distance_to(to) > 0.02:
		_route.append(to)   # (the lanes end at the middle of a tile: the last steps are his own)
	_ri = 0

func _on_way(dt: float) -> bool:
	if _ri >= _route.size():
		sultan.anim = "ry_stand"
		return true
	if _walk_to(sultan, _route[_ri], dt, PACE):
		_ri += 1
	_moved = true
	sultan.anim = "ry_walk"
	return false

func _in_march(dt: float) -> void:
	var s := sultan
	if march == null or march.over or not g.fest.acts.has(march):   # it has arrived: he stays where it ended and looks on
		march = null
		state = "post"
		post = s.pos
		post_face = head
		_route = PackedVector2Array()
		_ri = 0
		s.anim = "ry_stand"
		return
	if march.line.size() < 2:
		return
	var to := march.slot(BACK, 0.0)
	if _snap or g.fest.snap_for > 0:
		s.pos = to
		head = march.dir_at(march.s - BACK)
		s.node.rotation.y = a.yaw(head)
		_snap = true
		s.anim = "ry_stand"
		return
	_moved = not _walk_to(s, to, dt, 0.95)
	if not _moved and march.state != 1:
		a._face(s, march.dir_at(march.s - BACK), dt)
	s.anim = "ry_walk" if _moved else "ry_stand"

func _at_post(dt: float) -> void:
	if march != null and not march.over and g.fest.acts.has(march):
		state = "march"
		return
	if _on_way(dt):
		a._face(sultan, post_face, dt)

## The player has him: the stick moves him as it moves a villager, at his own pace; or he is at one of his deeds.
func _led(dt: float) -> void:
	var s := sultan
	s.led = true
	s.director = null
	if deed != "":
		_deed(dt)
		return
	var was := s.pos
	walk._drive(s, dt)
	_moved = s.pos != was
	s.anim = "ry_walk" if s.anim == "walk" or s.anim == "stroll" else "ry_stand"

## Called by Walk.walk: the player takes him.
func take() -> void:
	var s := sultan
	march = null
	_route = PackedVector2Array()
	_ri = 0
	deed = ""
	state = "walk"
	s.director = null
	s.led = true
	s.vel = 0.0
	s.lift = 0.0
	_near_at = 0.0

## Called by Walk.leave: the player lets him go. He walks back to the Palace and stands there until dusk.
func let_go() -> void:
	if sultan == null or state != "walk":
		return
	_stop_deed()
	var s := sultan
	s.led = false
	s.director = self
	s.vel = 0.0
	s.lift = 0.0
	s.state = "idle"
	state = "post"
	post = _fore() if g.find("istana") != null else s.pos
	post_face = _out(g.find("istana")) if g.find("istana") != null else head
	_way_to(post)

## The bearer a step behind with the canopy over him, the heralds before him.
func _attend(dt: float) -> void:
	var s := sultan
	var f := Vector2(sin(s.node.rotation.y), cos(s.node.rotation.y))
	head = f if _snap else head.rotated(clampf(head.angle_to(f), -TURN * dt, TURN * dt))
	bearer.pos = s.pos - head * OVER   # (the staff leans forward by just this much: AnimsCourt.TILT)
	bearer.node.rotation.y = a.yaw(head)
	bearer.lift = 0.092 if seated else s.lift   # (on the dais behind him)
	var perp := Vector2(-head.y, head.x)
	for k in heralds.size():
		var h := heralds[k]
		var side := -1.0 if k == 0 else 1.0
		var to := s.pos + head * AHEAD + perp * side * ASIDE
		if seated:
			to = s.pos - head * 0.08 + perp * side * 0.78
		elif deed == "alms" or deed == "bless":   # they stand back, not between him and whom he gives to
			to = s.pos - head * 0.4 + perp * side * 0.55
		elif state == "walk" and walk.stand(to, s.lift) < -0.5:   # no room before him: they keep close
			to = s.pos + head * 0.16 + perp * side * 0.27
		if _snap:
			h.pos = to
			h.node.rotation.y = a.yaw(head)
		elif _walk_to(h, to, dt, 1.5):
			a._face(h, head, dt)
		h.lift = 0.0 if seated else s.lift

## Where the middle of the canopy is, on the map: the check measures it against where he stands.
func canopy() -> Vector2:
	var f := Vector2(sin(bearer.node.rotation.y), cos(bearer.node.rotation.y))
	return bearer.pos + f * OVER

# ---------- the wave of bows ----------

## May this one be asked to bow just now: up and about, in nobody's care, not at a custom of their own.
func _free(u: Agents.Unit) -> bool:
	if u.gone or u.dead or not is_instance_valid(u.node) or not u.node.visible or u.lying or u.afloat or u.aboard:
		return false
	if u.director != null or u.held or u.led or u.tipsy > 0 or u.rite != "" or u.rest != null or u.state in ["sleep", "enter", "exit", "recover"]:   # (rest: the wounded, till they stand fit at their post again)
		return false
	return state == "walk" or not (u.role == "kin" and a.kith._of.has(u))   # (children at a game of their own are called out of it only for the player)

## How this one bows: by their people; whoever bears arms grounds them. The old who walk with a stick put it by where
## both hands are wanted for it; the Kadazan-Dusun and the Iban, whose bow leaves a hand free, bow leaning on it.
func _rite_of(u: Agents.Unit, near: bool) -> String:
	if u.age == 2 and not u.comm in ["melayu", "cina", "india"] and (u.node.get_meta(&"rig") as Anim.Rig).stick != "":
		return "ry_stick"
	if (u.role != "villager" and u.role != "kin") or u.kind == "pemburu":
		var it: Variant = (Chars.COSTUMES[u.kind] as Dictionary).get("item", "") if Chars.COSTUMES.has(u.kind) else ""
		if (it is Array and not (it as Array).is_empty()) or (it is String and it != ""):
			return "ry_guard"
	match u.comm:
		"melayu":
			var kneel := u.age == 1 and u.seat == "" and absf(u.lift) < 0.01 and u.pack == "" and (near or u.serial % 3 == 0)
			return "ry_sembah_k" if kneel else "ry_sembah"
		"cina": return "ry_gong"
		"india": return "ry_vanakkam"
	return "ry_dada"

func _bows(dt: float) -> void:
	_scan -= dt
	if _scan <= 0.0:
		_scan = SCAN
		_look_round()
	for rec: Bow in bows.values():
		_bow(rec, dt)

func _look_round() -> void:
	if a.has_foe() or state == "leave":
		return
	var s := sultan
	var most := 8 if Prefs.low else MOST
	for l: Array[Agents.Unit] in [a.folk, a.kin, a.guards, a.heroes]:
		for u: Agents.Unit in l:
			var q := u.pos.distance_squared_to(s.pos)
			if q > (NOTICE + 1.0) * (NOTICE + 1.0):
				stay.erase(u)
				continue
			if q > NOTICE * NOTICE or bows.has(u) or stay.has(u) or bows.size() >= most or a.clock < float(met.get(u, 0.0)) or not _free(u):
				continue
			if u.role == "kin":
				a.kith._leave_scene(u)
			var rec := Bow.new()
			rec.u = u
			rec.rite = _rite_of(u, false)
			bows[u] = rec

## The nearest grown-up who is bowing: a child does as they do.
func _elder_of(u: Agents.Unit) -> Bow:
	var best: Bow = null
	var bd := 6.5
	for rec: Bow in bows.values():
		var q := rec.u.pos.distance_squared_to(u.pos)
		if rec.u.age > 0 and rec.phase >= 1 and q < bd:
			bd = q
			best = rec
	return best

func _bow(rec: Bow, dt: float) -> void:
	var u := rec.u
	var s := sultan
	if u.gone or u.dead or not is_instance_valid(u.node) or not u.node.visible or u.director != null or u.led or u.lying or (u.rite != "" and u.rite != rec.rite):
		_release(rec, false)
		return
	u.gr = 1.0
	u.gm = s
	u.rite = rec.rite
	var q := u.pos.distance_to(s.pos)
	rec.t += dt
	var kid := u.age == 0
	match rec.phase:
		0:
			rec.awe = move_toward(rec.awe, 1.0 if kid else 0.0, dt * 4.0)
			var shown := _elder_of(u) if kid else null
			if q < BOW and ((not kid and rec.t > 0.3) or (kid and ((shown != null and shown.d > 0.5) or rec.t > 1.1))):
				if kid and shown != null:
					rec.rite = shown.rite if not shown.rite in ["ry_guard", "ry_sembah_k", "ry_stick"] else _rite_of(u, false)
				elif not kid:
					rec.rite = _rite_of(u, q < 0.95)
				u.rite = rec.rite
				rec.emptied = false
				rec.phase = 1
				rec.t = 0.0
			elif q > NOTICE + 0.6 or rec.t > 9.0:
				_release(rec, false)
				return
		1:
			rec.awe = move_toward(rec.awe, 0.0, dt * 5.0)
			rec.d = move_toward(rec.d, 1.0, dt * (3.4 if kid else (1.0 if u.age == 2 else 1.9)))
			var f := Vector2(sin(s.node.rotation.y), cos(s.node.rotation.y))
			var passed := q > BOW + 0.45 or (_moved and (u.pos - s.pos).dot(f) < -0.4)
			if rec.d >= 1.0 and not rec.said:
				rec.said = true
				_hail(u)
			if rec.d >= 1.0 and rec.t > HOLD_MIN + (0.5 if u.age == 2 else 0.0) and (passed or rec.t > HOLD_MAX):
				rec.phase = 2
				rec.t = 0.0
		2:
			rec.d = move_toward(rec.d, 0.0, dt * (2.6 if kid else (0.8 if u.age == 2 else 1.5)))
			if rec.d <= 0.0:
				rec.phase = 3
				rec.t = 0.0
		3:
			if rec.t > LOOK:
				_release(rec, true)
				return
	Chars.set_cue(u.node, Vector3(rec.d, rec.awe, 1.0))
	if not rec.emptied and rec.phase >= 1 and u.worn == rec.rite and u.pack == "" and not rec.rite in ["ry_guard", "ry_stick"] and (u.role == "villager" or u.role == "kin"):
		rec.emptied = true   # what they held is put down for it (and taken up again after: _calm)
		for slot: String in ["r", "l", "both"]:
			Chars.set_item(u.node, slot, "none")

func _release(rec: Bow, bowed: bool) -> void:
	var u := rec.u
	bows.erase(u)
	_calm(u, rec.rite)
	met[u] = a.clock + (AGAIN if bowed else 5.0)
	if bowed:
		stay[u] = true

## Somebody goes back to their day.
func _calm(u: Agents.Unit, rite: String) -> void:
	if u == null or not is_instance_valid(u.node):
		return
	Chars.set_cue(u.node, Vector3.ZERO)
	if u.gm == sultan or u.gm == null:
		u.gr = 0.0
		u.gm = null
	if u.rite == rite:
		u.rite = ""
		u.worn = "-"   # (dressed afresh: tools back in hand)

## People cheering or giving thanks for a moment.
func _cheer(u: Agents.Unit, rite: String, secs: float) -> void:
	if bows.has(u):
		_release(bows[u], true)
	u.gr = secs + 0.2
	u.gm = sultan
	u.rite = rite
	cheers.append([u, secs, rite])

func _cheering(dt: float) -> void:
	for e: Array in cheers.duplicate():
		e[1] = float(e[1]) - dt
		var u: Agents.Unit = e[0]
		if float(e[1]) <= 0.0 or u.gone or not is_instance_valid(u.node) or u.director != null:
			cheers.erase(e)
			_calm(u, e[2])
			met[u] = a.clock + AGAIN
			stay[u] = true

# ---------- a few words ----------

func _hail(u: Agents.Unit) -> void:
	var key := "say_" + (u.comm if T.has("say_" + u.comm) else "melayu")
	if u.age == 0:
		key = "say_kid" if u.serial % 2 == 0 else "say_kid2"
	elif u.age == 2 and u.serial % 2 == 0:
		key = "say_old"
	elif u.role != "villager" and u.role != "kin":
		key = "say_guard"
	say(u, key)

## A few words over somebody's head, when the view is close enough to read them and not too many are up: a bubble
## like any other (Bubbles), so that nothing else is put over the same head.
func say(u: Agents.Unit, key: String, always := false) -> void:
	if walk == null or walk.rig.zoom > Bubbles.ZOOM or walk.bubbles.has(u) or walk.bubbles.says.size() >= (Bubbles.MAX if always else 2) or (not always and a.clock < _say_at):
		return
	var text := t(key)
	if walk.bubbles.showing().has(text):   # (never the same words over two heads at once)
		return
	_say_at = a.clock + 2.6
	walk.bubbles.say(u, text, 2.6)

## Somebody whose mind is on the Sultan just now: bowing, thanking, called before the seat, or so near that he is
## what they look at. No small talk from them and no picture of their work over their head (Bubbles, Doing).
func minds(u: Agents.Unit) -> bool:
	if g.outing != null and g.outing.wave != self and g.outing.minds(u):   # (or on the litter or the elephant of a feast day)
		return true
	if sultan == null or u == null:
		return false
	return bows.has(u) or u.director == self or u.rite.begins_with("ry_") or (state != "leave" and u.pos.distance_squared_to(sultan.pos) < NOTICE * NOTICE)

# ---------- his deeds ----------

## What is at hand for him, looked for a few times a second.
func _at_hand() -> void:
	if a.clock < _near_at:
		return
	_near_at = a.clock + 0.15
	var s := sultan
	_n_alms = null
	_n_bless = null
	_n_seat = null
	if alms.size() < ALMS_MAX:
		var bd := ALMS_NEAR * ALMS_NEAR
		for l: Array[Agents.Unit] in [a.folk, a.kin]:
			for u: Agents.Unit in l:
				var q := u.pos.distance_squared_to(s.pos)
				if q < bd and u.pid > 0 and not alms.has(u.pid) and u.pack == "" and (bows.has(u) or _free(u)):
					bd = q
					_n_alms = u
	var best := BLESS_NEAR
	for b in g.blds:
		if absf(b.i + b.w() * 0.5 - s.pos.x) > 5.0 or absf(b.j + b.d() * 0.5 - s.pos.y) > 5.0:
			continue
		if (b.id == "istana" or b.id == "balai") and g.door(b).distance_to(s.pos) < SEAT_NEAR and _n_seat == null:
			_n_seat = b
		if blessed.has(b) or blessed.size() >= BLESS_MAX or D.is_decor(b.id) or D.flat(b.id) or b.id == "jalan" or b.id == "istana" or g.works.is_site(b) or b.woe != "" or int(D.B[b.id].get("workers", 0)) <= 0:
			continue
		var d := Vector2(clampf(s.pos.x, b.i, b.i + b.w()), clampf(s.pos.y, b.j, b.j + b.d())).distance_to(s.pos)
		if d < best:
			best = d
			_n_bless = b

func alms_to() -> Agents.Unit:
	_at_hand()
	return _n_alms

func bless_at() -> Game.Bld:
	_at_hand()
	return _n_bless

func seat_at() -> Game.Bld:
	_at_hand()
	return _n_seat

## What he can do just now: ["alms", "bless", "seat"] as far as each is at hand, or ["rise"] from the seat.
func offers() -> Array:
	if state != "walk":
		return []
	if deed == "seat":
		return ["rise"]
	if deed != "":
		return []
	var l: Array = []
	if alms_to() != null:
		l.append("alms")
	if bless_at() != null:
		l.append("bless")
	if seat_at() != null:
		l.append("seat")
	return l

func do(what: String) -> void:
	if state != "walk" or not offers().has(what):
		return
	_near_at = 0.0
	match what:
		"alms":
			deed_who = _n_alms
			alms[deed_who.pid] = true
			deed_d = (bows[deed_who] as Bow).d if bows.has(deed_who) else 0.0
			if bows.has(deed_who):
				_release(bows[deed_who], true)
			met[deed_who] = a.clock + AGAIN
			deed_who.gm = sultan
			deed_who.rite = _rite_of(deed_who, false)
			_expect(0.0)
			deed_at = sultan.pos
			var gap := deed_who.pos.distance_to(sultan.pos)
			if gap > ALMS_REACH:
				var p := deed_who.pos + (sultan.pos - deed_who.pos) / gap * ALMS_REACH
				if walk.stand(p, sultan.lift) > -0.5:
					deed_at = p
			if float(g.res.get("emas", 0.0)) >= ALMS_GOLD:
				g.res["emas"] = float(g.res["emas"]) - ALMS_GOLD
				g.changed.emit()
			Chars.set_item(sultan.node, "r", "ry_coins")
		"bless":
			deed_b = _n_bless
		"seat":
			deed_b = _n_seat
			var p := g.door(deed_b) + _out(deed_b) * 0.95
			deed_at = p if g.fest.free_at(p) and p.distance_to(sultan.pos) < SEAT_NEAR + 1.5 else sultan.pos
		"rise":
			_stop_deed()
			return
	deed = what
	deed_t = 0.0
	sultan.vel = 0.0
	walk._acts_key = "-"

func _deed(dt: float) -> void:
	var s := sultan
	if deed == "alms" and (deed_who == null or deed_who.gone or not is_instance_valid(deed_who.node)):
		_stop_deed()
		return
	if deed == "alms" and s.pos.distance_to(deed_at) > 0.02:   # first up to whoever is to have them
		_moved = true
		s.anim = "ry_walk"
		_walk_to(s, deed_at, dt, PACE)
		_expect(dt)
		return
	var was := deed_t
	deed_t += dt
	match deed:
		"alms":
			var u := deed_who
			a._face(s, u.pos - s.pos, dt)
			s.anim = "ry_give"
			if deed_t < 0.25:
				_expect(dt)
			if was < 0.25 and deed_t >= 0.25:
				_cheer(u, "ry_take", 3.7)
			if was < 1.45 and deed_t >= 1.45:   # the coins change hands
				Chars.set_item(s.node, "r", "none")
				Chars.set_item(u.node, "r", "ry_coins")
				g.floater.emit(u.node.position + Vector3(0, 0.95, 0), "+%d" % int(ALMS_JOY), "smile")
			if was < 2.3 and deed_t >= 2.3:
				say(u, "say_alms", true)
			if deed_t >= 3.0:
				if alms.size() >= ALMS_MAX:
					walk.ui.toast(t("alms_all"), 0)
				_stop_deed()
		"bless":
			var b := deed_b
			if b == null or not g.blds.has(b):
				_stop_deed()
				return
			var c := b.center()
			a._face(s, Vector2(c.x, c.z) - s.pos, dt)
			s.anim = "ry_bless"
			if was < 1.0 and deed_t >= 1.0:
				_pennant(b)
				g.floater.emit(c + Vector3(0, 1.3, 0), "", "star")
				var first := true
				for u: Agents.Unit in a.folk:
					if u.work == b and u.pos.distance_to(s.pos) < 5.0 and u.pack == "" and (bows.has(u) or _free(u)):
						_cheer(u, "cheer", 2.6)
						if first:
							say(u, "say_bless", true)
							first = false
			if deed_t >= 3.2:
				_stop_deed()
		"seat":
			_sit(dt)

## Whoever is to have the alms stands still for it, straightening up if they were bowing.
func _expect(dt: float) -> void:
	deed_d = move_toward(deed_d, 0.0, dt * 2.0)
	deed_who.gr = 1.0
	Chars.set_cue(deed_who.node, Vector3(deed_d, 0.0, 1.0))

## Everything of a deed is put away; he stands where he is.
func _stop_deed() -> void:
	if deed == "alms" and deed_who != null and deed_t < 0.25:   # (broken off before the coins were held out)
		_calm(deed_who, deed_who.rite)
	if sultan != null and is_instance_valid(sultan.node):
		Chars.set_item(sultan.node, "r", "")
		Chars.set_seat(sultan.node, "")
		Chars.set_cue(sultan.node, Vector3.ZERO)
		sultan.lift = 0.0
		sultan.anim = "ry_stand"
	for gst: Guest in guests:
		_send_off(gst)
	guests.clear()
	if seat_node != null and is_instance_valid(seat_node):
		seat_node.queue_free()
	seat_node = null
	seated = false
	deed = ""
	deed_who = null
	deed_b = null
	if walk != null:
		walk._acts_key = "-"

static func mesh(id: String) -> ArrayMesh:
	if not _mesh.has(id):
		_mesh[id] = CourtFigs.pennant() if id == "pennant" else CourtFigs.seat()
	return _mesh[id]

## The yellow pennant by the door of a place he has blessed. It changes nothing of what the place makes.
func _pennant(b: Game.Bld) -> void:
	if blessed.has(b):
		return
	var out := _out(b)
	var side := Vector2(-out.y, out.x)
	if side.x + side.y < 0.0:   # the side of the door that is nearer to the camera, where he and his people do not hide it
		side = -side
	var p := g.door(b) + side * 0.5 + out * 0.05
	var mi := MeshInstance3D.new()
	mi.mesh = mesh("pennant")
	mi.position = Vector3(p.x, a.ground_y(p), p.y)
	mi.rotation.y = a.yaw(out) - PI * 0.5
	add_child(mi)
	blessed[b] = mi

## Sitting in state: he goes to the seat, sits, and the nearest people come and bow to him one after the other.
func _sit(dt: float) -> void:
	var s := sultan
	var out := _out(deed_b) if deed_b != null and g.blds.has(deed_b) else head
	if not seated:
		var there := _walk_to(s, deed_at, dt, PACE) or deed_t > 6.0
		_moved = not there
		s.anim = "ry_walk"
		if not there:
			return
		seated = true
		deed_t = 0.0
		_all_t = 0.0
		seat_node = MeshInstance3D.new()
		seat_node.mesh = mesh("seat")
		seat_node.position = Vector3(s.pos.x, a.ground_y(s.pos), s.pos.y)
		seat_node.rotation.y = a.yaw(out)
		add_child(seat_node)
		Chars.set_seat(s.node, "floor")
		s.lift = 0.145
		s.sl = 0.145
		_call_guests(out)
	if walk._joy_v.length() > 0.5 and deed_t > 0.8:   # the stick: he rises
		_stop_deed()
		return
	a._face(s, out, dt)
	s.anim = "ry_seat"
	var nod := 0.0
	var turn: Guest = null
	for gst: Guest in guests:
		if gst.phase < 4 and turn == null:
			turn = gst
	for gst: Guest in guests.duplicate():
		var u := gst.u
		if u.gone or not is_instance_valid(u.node) or (gst.phase > 0 and u.director != self):
			guests.erase(gst)
			continue
		gst.t += dt
		match gst.phase:
			0:
				if u.held:
					a.go(u, gst.spot)
					gst.phase = 1
					gst.t = 0.0
			1:
				u.anim = "walk"
				if a.step(u, dt) or gst.t > 14.0:
					gst.phase = 2
			2:
				u.anim = "idle"
				a._face(u, s.pos - u.pos, dt)
				if gst == turn:
					gst.phase = 3
					gst.t = 0.0
			3:
				u.anim = gst.rite
				a._face(u, s.pos - u.pos, dt)
				gst.d = move_toward(gst.d, 1.0 if gst.t < 2.6 else 0.0, dt * 1.6)
				Chars.set_cue(u.node, Vector3(gst.d, 0.0, 1.0))
				nod = gst.d
				if gst.t > 0.9 and gst.t - dt <= 0.9:
					say(u, "say_seat" if u.comm == "melayu" else "say_" + u.comm, true)
				if gst.t >= 2.6 and gst.d <= 0.0:
					gst.phase = 4
					Chars.set_cue(u.node, Vector3.ZERO)
			4:
				u.anim = "watch"
				a._face(u, s.pos - u.pos, dt)
		if gst.phase > 0:
			a._animate(u, dt)
	Chars.set_cue(s.node, Vector3(nod, 0, 0))
	if turn == null and not guests.is_empty():
		_all_t += dt
		if _all_t > 2.5:   # all have bowed: they go back to their day
			for gst: Guest in guests:
				_send_off(gst)
			guests.clear()

func _call_guests(out: Vector2) -> void:
	var s := sultan
	var l: Array = []
	for group: Array[Agents.Unit] in [a.folk, a.kin]:
		for u: Agents.Unit in group:
			if u.pos.distance_to(s.pos) < GUEST_FAR and u.pack == "" and u.seat == "" and (bows.has(u) or _free(u)):
				l.append(u)
	l.sort_custom(func(x: Agents.Unit, y: Agents.Unit) -> bool:
		var dx := x.pos.distance_squared_to(s.pos)
		var dy := y.pos.distance_squared_to(s.pos)
		return dx < dy or (dx == dy and x.serial < y.serial))
	var n := mini(l.size(), 4 if Prefs.low else GUESTS)
	for k in n:
		var u: Agents.Unit = l[k]
		if bows.has(u):
			_release(bows[u], true)
		for e: Array in cheers.duplicate():
			if e[0] == u:
				cheers.erase(e)
				_calm(u, e[2])
		var gst := Guest.new()
		gst.u = u
		gst.rite = _rite_of(u, k % 2 == 0)
		var ang := (k - (n - 1) * 0.5) * 0.46
		gst.spot = s.pos + out.rotated(ang) * (1.6 + 0.25 * (k % 2))   # (a wide half ring: he is seen between them)
		u.director = self   # (Agents lets go of them at its next step: then they set out)
		guests.append(gst)

func _send_off(gst: Guest) -> void:
	var u := gst.u
	if u == null or not is_instance_valid(u.node):
		return
	Chars.set_cue(u.node, Vector3.ZERO)
	if u.director == self:
		u.director = null
	u.worn = "-"
	met[u] = a.clock + AGAIN
	stay[u] = true

# ---------- on the screen (asked by Walk) ----------

func doing(u: Agents.Unit) -> String:
	if u != sultan:
		return t("do_attend")
	if deed == "seat":
		return t("do_seat")
	match state:
		"march": return t("do_march")
		"walk": return t("do_walk")
		"leave": return t("do_home")
	return t("do_post") if _ri >= _route.size() else t("do_home")

func name_of(u: Agents.Unit) -> String:
	return t("name") if u == sultan else t("name_%d" % (u.variant % 3))

## The card of the Sultan or one of his people, in the place of a villager's (Walk._draw_card).
func card(w: Walk) -> void:
	var u := w.who
	var full := w.mode == "card"
	var key := "court|%s|%d|%d|%s|%s" % [w.mode, u.serial, L.lang, can_take(), doing(u)]
	if key == w._key:
		return
	w._key = key
	var ui := w.ui
	for c in w.card.get_children():
		c.queue_free()
		w.card.remove_child(c)
	w.say = null
	w.card.add_theme_stylebox_override("panel", ui.sbox(Color(UI.PAPER, 0.96), UI.R_PANEL, UI.TEAK, 3, 10 if full else 7))
	var col := ui.vbox(8)
	w.card.add_child(col)
	var h := ui.hbox(9)
	col.add_child(h)
	h.add_child(ui.pic(Chars.face_key(u.kind, u.variant, 1, "", ""), 62 if full else 44, true))
	var v := ui.vbox(0)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(v)
	v.add_child(ui.lbl(name_of(u), 22 if full else 19, UI.MAROON))
	w.word = ui.lbl(doing(u), 18 if full else 16, UI.INK)
	w.word.custom_minimum_size = Vector2(112, 0)
	v.add_child(w.word)
	if w.mode == "walk":
		h.add_child(ui.ibtn("back", w.leave, 1, t("down")))
		return
	var x := ui.ibtn("close", w.close, 1)
	x.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	if not full:
		if u == sultan and can_take():
			h.add_child(ui.ibtn("walk", w.walk, 2, t("walk")))
		h.add_child(x)
		return
	h.add_child(x)
	if u != sultan or not can_take():
		return
	var wide := minf(330.0, w.root.get_viewport_rect().size.x - 60.0)
	var line := ui.lbl(t("card"), 16, UI.TEAK, true)
	line.custom_minimum_size = Vector2(wide, 0)
	col.add_child(line)
	var b := ui.ibtn("walk", w.walk, 2, t("walk"), 30)
	b.custom_minimum_size = Vector2(wide, 64)
	b.add_theme_font_size_override("font_size", 22)
	col.add_child(b)

## His buttons while the player walks him, in the place of a villager's (Walk._actions).
func buttons(w: Walk) -> void:
	var l := offers()
	var key := "court" + str(l) + str(L.lang)
	w.acts.visible = not w.ui.hidden
	if key == w._acts_key:
		return
	w._acts_key = key
	for c in w.acts.get_children():
		w.acts.remove_child(c)
		c.queue_free()
	for what: String in l:
		var b := w.ui.ibtn({"alms": "coin", "bless": "star", "seat": "sit", "rise": "up"}[what], do.bind(what), 1 if what == "rise" else 2, t(what), 34, true)
		b.custom_minimum_size = Vector2(84, 78)
		w.acts.add_child(b)
