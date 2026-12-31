class_name Customs
extends RefCounted
## Everyday manners: what two people do when they meet, by who they are to one another. A Malay child takes the hand of
## a parent or an elder in both hands and touches it with the brow (salam cium tangan); a Chinese child calls the elder
## first and bows with fist in palm, or brings tea with both hands; a Tamil child touches the elder's feet and is
## blessed; the betel box is held out to a visitor; rice wine is offered at the ladder, never to a Muslim; a plate goes
## over the fence, of something the neighbours may eat; one bows a little in passing before the old. What is used, what
## was left out and on whose word: docs/CUSTOMS.md. The motions are in AnimsCustoms.
##
## How it runs. Nobody is searched for: Agents.greet (two people passing near the camera, or the player's own villager
## greeting somebody) asks `meet` first, and once a second ONE child, elder or householder is looked at for somebody of
## their own near them (`_seek`). A rite borrows the two the way a greeting does (Unit.gr / gm, with Unit.rite as what
## they play), so whatever would call them away (a festival, the player's hand, illness, a talk that is broken off) ends
## it at once and leaves both free. One of them walks the last steps so that they stand right for it, side on to the
## camera and a little open to it; then both play on one clock, and are told every step where the other's hand, head
## and feet are (Anim.Rig.cue / cue2).
## Not in a storm, a flood or a raid, not at night, not for the busy, never in a Cabaran run (it would change its
## timing), and only a few at a time (one with Saver on). Nothing of it is in the save but which customs the player
## has been told about.

const KIND := {"cium": "kiss", "salam": "mid", "teh": "pass", "sirih": "pass", "tuak": "pass", "minum": "pass", "juadah": "pass",
	"beban": "pass", "kaki": "feet", "hormat": "apart", "yi": "apart", "naik": "apart", "lalu": "lalu", "kolam": "solo"}
## What the one who begins (a: the younger, the giver, the guest) and the other (b) play.
const ANIMS := {"cium": ["cs_cium", "cs_restu"], "salam": ["cs_salam", "cs_salam"], "hormat": ["cs_hail", "cs_reply"], "yi": ["cs_yi", "cs_yi_back"],
	"teh": ["cs_give_tea", "cs_take_tea"], "sirih": ["cs_give_sirih", "cs_take_sirih"], "tuak": ["cs_give_wine", "cs_take_wine"],
	"minum": ["cs_give_water", "cs_take_water"], "juadah": ["cs_give_dish", "cs_take_dish"], "beban": ["cs_give_load", "cs_take_load"],
	"kaki": ["cs_pada", "cs_asirvad"], "lalu": ["cs_lalu", "cs_nod"], "naik": ["cs_shoes", "cs_invite"], "kolam": ["kolam_draw", ""]}
const SECS := {"lalu": 1.9, "kolam": 14.0}   # the others last as long as their animation
## One line the first time a custom is seen: [中文, English, Bahasa Melayu].
const NOTE := {
	"cium": ["吻手礼：双手捧起长辈的手，低头轻轻一贴。", "Salam cium tangan: the elder's hand is taken in both hands and the face lowered to it.", "Salam cium tangan: tangan orang tua disambut dua tangan dan dicium."],
	"salam": ["握手礼：双手轻轻一握，再把手放到心口。", "Salam: hands lightly clasped, then the right hand to the heart.", "Bersalam: tangan disambut lembut, lalu dibawa ke dada."],
	"hormat": ["各用各的礼数问好，对方也照样回礼。", "Each greets in their own way, and is answered in the other's.", "Masing-masing memberi hormat cara sendiri, dan dibalas."],
	"yi": ["作揖：孩子先叫人，拱手弯腰；长辈含笑点头。", "The child calls the elder first, and bows with fist in palm.", "Anak menegur dahulu, lalu tunduk dengan tangan bertangkup."],
	"teh": ["敬茶：双手奉上，长辈双手接过。", "Tea for an elder, held out and taken with both hands.", "Teh untuk orang tua, dihulur dan disambut dengan dua tangan."],
	"sirih": ["请吃槟榔：捧出槟榔盒，客人取一口。", "The betel box is held out, and the guest takes a quid.", "Tepak sirih dihulur, tetamu mengambil sekapur sirih."],
	"tuak": ["迎客酒：在梯口双手奉上一杯米酒。", "Rice wine for the guest at the ladder, with both hands.", "Tuak untuk tetamu di kepala tangga, dengan dua tangan."],
	"minum": ["孩子双手给长辈端来一碗水。", "A child brings an elder water, with both hands.", "Anak menghulur air kepada orang tua dengan dua tangan."],
	"juadah": ["隔着篱笆送一盘%s给邻居。", "Over the fence: a plate of %s for the neighbours.", "Dari pagar ke pagar: sepinggan %s untuk jiran."],
	"beban": ["帮长辈提东西。", "An elder's load is carried for them.", "Barang orang tua tolong dibawakan."],
	"kaki": ["触足礼：俯身触长辈的脚，长辈抬手祝福。", "The elder's feet are touched, and a hand is raised in blessing.", "Kaki orang tua disentuh, lalu direstui dengan tangan."],
	"lalu": ["从长辈面前走过：弯一弯腰，右手低低伸着。", "Passing before an elder: a small bow, the right hand held low.", "Lalu di depan orang tua: tunduk sedikit, tangan kanan dihulur ke bawah."],
	"naik": ["串门：在梯口问好，脱了鞋才上屋。", "Calling in: a greeting at the ladder, and the shoes come off.", "Bertandang: memberi salam di tangga, kasut ditanggalkan."],
	"kolam": ["清早在门口用米粉画吉祥图案。", "A kolam is drawn in rice flour at the door at dawn.", "Kolam dilukis dengan tepung beras di muka pintu pada waktu subuh."],
}
## What goes over the fence: who makes it, and what is in it. Nobody is ever handed what they may not eat (`may_eat`).
const FOODS := [
	{"id": "kuih", "name": ["糕点", "kuih", "kuih"], "from": ["melayu", "cina", "india", "kadazan", "iban"]},
	{"id": "buah", "name": ["水果", "fruit", "buah-buahan"], "from": ["melayu", "cina", "india", "kadazan", "iban"]},
	{"id": "pulut", "name": ["糯米饭", "sticky rice", "pulut"], "from": ["melayu", "kadazan", "iban"]},
	{"id": "vadai", "name": ["炸豆饼", "vadai", "vadai"], "from": ["india"]},
	{"id": "rendang", "name": ["仁当牛肉", "beef rendang", "rendang daging"], "from": ["melayu"], "beef": true},
	{"id": "bakcang", "name": ["肉粽", "pork dumplings", "bak cang"], "from": ["cina"], "pork": true},
	{"id": "jeruk", "name": ["腌山猪肉", "pickled wild boar", "jeruk babi hutan"], "from": ["kadazan", "iban"], "pork": true},
	{"id": "tapai", "name": ["甜酒酿", "sweet fermented rice", "tapai"], "from": ["kadazan", "iban"], "alcohol": true},
]
const WEIGHT := {"cium": 5.0, "yi": 4.0, "teh": 3.0, "kaki": 2.5, "minum": 3.0, "beban": 1.5, "salam": 3.0, "naik": 2.0, "sirih": 2.5, "tuak": 2.5, "juadah": 2.5, "lalu": 4.0, "hormat": 1.0}
const GREETS := ["cium", "kaki", "yi", "salam", "naik", "hormat"]   # what a greeting by the player's own villager may become, in this order
const FREE := ["idle", "stroll", "rest", "ev_walk", "ev_out", "home", "go", "to_work"]
const BOATS := ["jeti", "pangkalan", "pelabuhan"]   # who works here goes out on the water
const MOST := 3             # rites at one time...
const MOST_LOW := 1         # ...with Saver on
const PAUSE := [14.0, 26.0] # seconds between rites that begin by themselves
const AGAIN := 80.0         # the same person not sooner than this
const OPEN := 0.6           # how far (radians) both turn from one another towards the camera
const OPEN_APART := 0.9     # ...where they greet without touching
const HAND_FWD := 0.13      # how far before them the elder holds out the hand (model units)
const HAND_CHILD := 0.2     # ...and how high: for a child, for a grown son or daughter
const HAND_GROWN := 0.285
const FEET_FWD := 0.08      # the toes of somebody, before the middle of them
const FEET_NEAR := 0.255     # how near the younger one comes to them
const STEP := 0.12          # the step the younger one takes up to the feet, and back again
const TO_CAM := 0.04       # how far towards the camera the hands meet (model units)
const COME := 5.0           # seconds to get into place before it is given up

## Two figures and where their hands meet. (The review sheets pose such pairs without any kampung.)
class Pair:
	var id := ""
	var na: Node3D
	var nb: Node3D
	var age_a := 1
	var m := Vector3.ZERO      # where the hands meet
	var f := Vector3.ZERO      # the elder's feet

class Rite extends Pair:
	var a: Agents.Unit
	var b: Agents.Unit          # null: a custom for one
	var why := ""               # jumpa (met on the way), pagi (leaving home in the morning), pulang (home again), belayar (before going out on the water), saya (the player's own greeting)
	var playing := false
	var t := 0.0
	var secs := 0.0
	var pa := Vector2.ZERO
	var pb := Vector2.ZERO
	var ya := 0.0
	var yb := 0.0
	var mover: Agents.Unit
	var dir := Vector2.ZERO     # lalu: the way a goes
	var food := ""
	var sa := Vector2.ZERO      # where the two stood when it began (review: the rule is asked for that moment)
	var sb := Vector2.ZERO

var g: Game
var rites: Array[Rite] = []
var seen := {}              # customs the player has been told about (the only thing that is saved)
var count := {}             # how often each has been played to its end (review)
var last: Rite              # the last one begun (review)
var broke := ""             # why the last one was broken off (review)
var off := false            # checks: nothing begins by itself
var _next := 8.0
var _seek_t := 3.0
var _k := 0
var _f := 0
var _kolam_day := -1
var _rng := Luck.dice()   # its own dice: the kampung's luck is not touched

func _init(game: Game) -> void:
	g = game

func clear() -> void:
	stop_all()
	seen = {}
	count = {}
	_next = 8.0

func save() -> Array:
	return seen.keys()

func load_from(d: Variant) -> void:
	stop_all()
	seen = {}
	if d is Array:
		for id: Variant in d:
			if KIND.has(str(id)):
				seen[str(id)] = true

# ---------- who may be offered what ----------

static func muslim(comm: String) -> bool:
	return not bool(D.COMM_INFO[comm]["tuak"])   # (the game's own word for it: see D.may_work)

## No pork and nothing fermented for Muslims, no beef for Hindus.
static func may_eat(comm: String, food: Dictionary) -> bool:
	if muslim(comm) and (food.get("pork", false) or food.get("alcohol", false)):
		return false
	return not (comm == "india" and food.get("beef", false))

static func may_drink(comm: String) -> bool:
	return bool(D.COMM_INFO[comm]["tuak"])

static func food(id: String) -> Dictionary:
	for f: Dictionary in FOODS:
		if f["id"] == id:
			return f
	return {}

## Something of the giver's kitchen that the other may eat ("" = nothing).
func food_for(from: String, to: String) -> String:
	var ok: Array = []
	for f: Dictionary in FOODS:
		if (f["from"] as Array).has(from) and may_eat(to, f) and may_eat(from, f):
			ok.append(f["id"])
	return "" if ok.is_empty() else str(ok[_rng.randi() % ok.size()])

# ---------- who is who ----------

## Of one family: husband and wife, parent and child, or of one house.
static func kin(u: Agents.Unit, m: Agents.Unit) -> bool:
	return (u.wed > 0 and u.wed == m.pid) or Agents.family(u, m) or (u.home != null and u.home == m.home)

func at_door(u: Agents.Unit, r: float) -> bool:
	return u.home != null and g.blds.has(u.home) and u.pos.distance_to(g.door(u.home)) < r

func _neighbours(u: Agents.Unit, m: Agents.Unit) -> bool:
	return u.home != null and m.home != null and u.home != m.home and g.door(u.home).distance_to(g.door(m.home)) < 7.0

## Every custom these two could keep just now: [[id, the one who begins, the other], ...]. This is the whole rule book.
func options(u: Agents.Unit, m: Agents.Unit, why := "jumpa") -> Array:
	var out: Array = []
	var j := u            # the younger
	var s := m            # the older
	if m.age < u.age:
		j = m
		s = u
	var fam := kin(u, m)
	var c := j.comm
	if u.comm == m.comm:
		match c:
			"melayu":
				if j.age < s.age:
					# a child kisses the hand of its own people and of every elder; grown people only within the
					# family, or man to man and woman to woman
					if (j.age == 0 and (fam or s.age == 2)) or (j.age == 1 and (fam or j.fem == s.fem)):
						out.append(["cium", j, s])
				elif j.age >= 1 and (fam or j.fem == s.fem):
					out.append(["salam", u, m])
			"cina":
				if j.age < s.age and (fam or s.age == 2):
					out.append(["yi", j, s])
					if at_door(j, 4.0) or at_door(s, 4.0):
						out.append(["teh", j, s])
			"india":
				if j.age < s.age and fam:
					out.append(["kaki", j, s])
			_:
				if j.age == 0 and s.age == 2 and (at_door(j, 4.0) or at_door(s, 4.0)):
					out.append(["minum", j, s])
	if j.age < s.age and s.age == 2:
		out.append(["beban", s, j])   # (the elder hands the basket over)
		if c == "melayu" and why == "jumpa" and j.vel > 0.05 and s.vel <= 0.05:
			out.append(["lalu", j, s])
	if u.age >= 1 and m.age >= 1 and not fam:
		for two: Array in [[m, u], [u, m]]:   # (where two doors are close together, either may be the one at home)
			var host: Agents.Unit = two[0]
			var guest: Agents.Unit = two[1]
			if not at_door(host, 1.8):
				continue
			out.append(["naik", guest, host])
			out.append(["sirih", host, guest])
			if host.comm in ["kadazan", "iban"] and may_drink(host.comm) and may_drink(guest.comm):
				out.append(["tuak", host, guest])
			if _neighbours(host, guest) and food_for(host.comm, guest.comm) != "":
				out.append(["juadah", host, guest])
	if out.is_empty() and j.age + s.age > 0:
		# people of two communities, or a Malay man and woman who are not of one family: no hand is taken; each
		# greets in their own way, the younger first
		if u.comm != m.comm or (c == "melayu" and (j.fem != s.fem or j.age == 0)):
			out.append(["hormat", j, s])
	return out

func fits(id: String, x: Agents.Unit, y: Agents.Unit, why := "jumpa") -> bool:
	if id == "kolam":
		return y == null and x.comm == "india" and x.fem and x.age >= 1
	for o: Array in options(x, y, why):
		if o[0] == id and o[1] == x and o[2] == y:
			return true
	return false

func _choose(u: Agents.Unit, m: Agents.Unit, why: String) -> Array:
	var l := options(u, m, why)
	if l.is_empty():
		return []
	if why == "saya":   # the player's villager greets: a greeting it is
		for id: String in GREETS:
			for o: Array in l:
				if o[0] == id:
					return o
		return []
	var sum := 0.0
	for o: Array in l:
		sum += float(WEIGHT[o[0]])
	var x := _rng.randf() * sum
	for o: Array in l:
		x -= float(WEIGHT[o[0]])
		if x <= 0.0:
			return o
	return l[0]

# ---------- when ----------

## A quiet hour of the day: no rain, storm, flood or raid, people up, and no short run being played.
func calm() -> bool:
	return g.run == null and not g.sky.raining and g.haz.storm <= 0.0 and g.haz.level <= 0.0 and not g.agents.has_foe() and g.phase() != "sleep"

func _cap() -> int:
	return MOST_LOW if Prefs.low else MOST

func in_rite(u: Agents.Unit) -> Rite:
	for r in rites:
		if r.a == u or r.b == u:
			return r
	return null

## Free for it: up and about with empty hands, not at work, not in anybody else's care.
func ready(u: Agents.Unit, led_ok := false) -> bool:
	if u == null or u.gone or u.dead or not is_instance_valid(u.node) or not u.node.visible or not (u.role == "villager" or u.role == "kin"):
		return false
	if u.ill > 0.0 or u.lying or u.director != null or u.held or u.fighter or u.tipsy > 0 or u.afloat or u.aboard or u.gr > 0.0 or u.rite != "":
		return false
	if u.cargo != "" or u.pack != "" or u.seat != "" or u.visit != null or u.tip_t > 0.0 or absf(u.lift) > 0.005 or absf(u.sl) > 0.005:   # (on a veranda, a boat, a bench)
		return false
	if u.led:
		return led_ok
	if u.role == "kin":   # (on the way to a game with others, or waiting there for them: called away, the game would be over for all)
		var s: Kin.Scene = g.agents.kith._of.get(u)
		return u.state in ["idle", "go", "there"] and (s == null or s.who.size() == 1)
	return u.state in FREE

## Asked by Agents.greet: have these two a custom of their own? True: they are at it, and the plain greeting is not needed.
func meet(u: Agents.Unit, m: Agents.Unit) -> bool:
	if not calm():
		return false
	var mine := u.led or m.led
	if not mine and (off or g.agents.clock < _next or rites.size() >= _cap()):
		return false
	if mine:   # somebody busy with a thing of their own leaves it for the player's greeting
		var other := m if u.led else u
		if not ready(other) and _loose(other):
			g.agents.kith._leave_scene(other)
	if not ready(u, true) or not ready(m, true):
		broke = "not free for it"
		return false
	var o := _choose(u, m, "saya" if mine else "jumpa")
	return not o.is_empty() and start(o[0], o[1], o[2], "saya" if mine else "jumpa")

## Once a second: one child or elder is looked at for somebody of their own house near them, or one householder for a
## caller at the door. (That is one walk through the list of people a second, not one a frame.)
func _seek() -> void:
	var ag = g.agents
	if off or not calm() or ag.clock < _next or rites.size() >= _cap():
		return
	var t: float = g.sky.t
	var morning := t >= D.WAKE_AT or t < 0.09
	var c: Agents.Unit = null
	_k += 1
	if _k % 3 != 0 and not ag.kin.is_empty():
		c = ag.kin[_k % ag.kin.size()]
	elif not ag.folk.is_empty():
		_f += 1
		c = ag.folk[_f % ag.folk.size()]
		if c.comm == "india" and c.fem and morning and _kolam_day != g.day and ready(c) and at_door(c, 1.6) and (c.seen or Agents.HEADLESS):
			_kolam_day = g.day
			start("kolam", c, null, "pagi")
			return
	if c == null or not (c.seen or Agents.HEADLESS) or not _loose(c):
		return
	var best: Agents.Unit = null
	var bd := 2.8 * 2.8
	for l: Array[Agents.Unit] in [ag.kin, ag.folk]:
		for m: Agents.Unit in l:
			if m == c or m.pos.distance_squared_to(c.pos) >= bd or m.age == c.age and c.role == "kin":
				continue
			if (c.role == "kin") != (m.home == c.home) or not _loose(m) or options(c, m, "rumah").is_empty():
				continue
			bd = m.pos.distance_squared_to(c.pos)
			best = m
	if best == null:
		return
	var why := "jumpa"
	if c.role == "kin":
		var grown := best if best.role == "villager" else c
		why = ("belayar" if grown.work != null and grown.work.id in BOATS else "pagi") if morning else ("pulang" if t > D.WORK_END - 0.03 and t < D.SLEEP_AT else "jumpa")
	var o := _choose(c, best, why)
	if o.is_empty():
		return
	for x: Agents.Unit in [c, best]:
		if x.role == "kin":
			g.agents.kith._leave_scene(x)   # (they were by themselves at something: see _loose)
	start(o[0], o[1], o[2], why)

## Ready, or a child or elder busy with something of their own that can wait (not a game with others).
func _loose(u: Agents.Unit) -> bool:
	if ready(u):
		return true
	if u.role != "kin" or u.state != "play" or u.led or u.gr > 0.0 or u.rite != "" or u.director != null or u.gone or not u.node.visible:
		return false
	var s: Kin.Scene = g.agents.kith._of.get(u)
	return s != null and s.who.size() == 1 and not (s.what in ["lamp", "call", "school"])

# ---------- beginning ----------

## Begins custom `id` between x (who begins) and y. False: no room for it where they stand, or it is not theirs.
func start(id: String, x: Agents.Unit, y: Agents.Unit, why := "jumpa") -> bool:
	if not KIND.has(id) or in_rite(x) != null or (y != null and in_rite(y) != null):
		return false
	var ag = g.agents
	var r := Rite.new()
	r.id = id
	r.a = x
	r.b = y
	r.why = why
	r.na = x.node
	r.nb = y.node if y != null else null
	r.age_a = x.age
	r.secs = float(SECS.get(id, Chars.anim_info(ANIMS[id][0]).get("len", 4.0)))
	if id == "juadah":
		r.food = food_for(x.comm, y.comm)
		if r.food == "":
			return false
	if id == "tuak" and not (may_drink(x.comm) and may_drink(y.comm)):
		return false
	r.sa = x.pos
	r.sb = y.pos if y != null else x.pos
	if not _place(r):
		broke = "no room for " + id
		return false
	rites.append(r)
	last = r
	_next = ag.clock + _rng.randf_range(PAUSE[0], PAUSE[1])
	for u: Agents.Unit in [x, y]:
		if u == null:
			continue
		u.gr = COME + r.secs + 2.0
		u.gm = y if u == x else x
		u.rite = "idle"
		u.vel = 0.0
		u.off = Vector2.ZERO
		u.hail = ag.clock + AGAIN
		u.glance = ag.clock + COME + r.secs + 2.0
		Chars.set_seat(u.node, "")
		if u.gm != null:
			Chars.look(u.node, u.gm.node.position + Vector3(0, 0.45 * u.gm.node.scale.y, 0))
	if r.mover == null:
		_play(r)
	return true

## Where the two are to stand, and which of them walks there. The one who stays is the elder or the host, unless the
## other is in the player's hand; the line between them lies across the camera's view where there is room for that.
func _place(r: Rite) -> bool:
	var ag = g.agents
	var x := r.a
	var y := r.b
	if y == null:
		r.pa = x.pos
		r.ya = atan2(Front.CAM.x, Front.CAM.y) - 0.5
		return true
	if KIND[r.id] == "lalu":
		r.dir = Vector2(sin(x.node.rotation.y), cos(x.node.rotation.y))
		r.pa = x.pos
		r.pb = y.pos
		# before the elder, not through them: they are ahead, a good step to one side of the way
		var ahead := (y.pos - x.pos).dot(r.dir)
		var aside := absf((y.pos - x.pos).dot(Vector2(r.dir.y, -r.dir.x)))
		return ahead > 0.1 and ahead < 0.85 and aside > 0.24 and aside < 0.8 and ag._open_way(x.pos, x.pos + r.dir * 0.9, 0.15)
	var gap := gap_of(r.id, x.node.scale.y, y.node.scale.y, x.age, (x.node.get_meta(&"rig") as Anim.Rig).head_s)
	var still := y   # the elder, or the one at their own door, stays where they are
	var goes := x
	if r.id in ["beban", "sirih", "tuak", "juadah"]:
		still = x
		goes = y
	if goes.led and not still.led:   # the player's own villager is not walked about: the other comes to them
		var keep := still
		still = goes
		goes = keep
	var side := Vector2(Front.CAM.y, -Front.CAM.x)
	var now := goes.pos - still.pos
	if now.length() < 0.01:
		now = side
	# the one who comes stands to the left as we see them, where faces and hands show best, unless that is clear round the other
	var first := side if side.dot(now) > 0.5 * now.length() else -side
	var tries: Array[Vector2] = [first, first.rotated(0.6), first.rotated(-0.6), now.normalized(), -first]
	for d: Vector2 in tries:
		var to := still.pos + d * gap
		if to.distance_to(goes.pos) > 1.6 or not ag._room_at(to) or (to.distance_to(goes.pos) > 0.05 and not ag._open_way(goes.pos, to, 0.15)):
			continue
		if absf(ag.ground_y(to) - ag.ground_y(still.pos)) > 0.012:   # (on a slope the hands would not meet)
			continue
		r.mover = goes if to.distance_to(goes.pos) > 0.02 else null
		var pg := to
		var ps := still.pos
		r.pa = pg if goes == x else ps
		r.pb = ps if goes == x else pg
		r.ya = _yaw(r.pb - r.pa, open_of(r.id))
		r.yb = _yaw(r.pa - r.pb, open_of(r.id))
		return true
	return false

## Facing along d, opened towards the camera.
static func _yaw(d: Vector2, open := OPEN) -> float:
	var turn := clampf(d.angle_to(Front.CAM), -open, open)
	var e := d.rotated(turn)
	return atan2(e.x, e.y)

## How far both turn from one another towards the camera: more where nothing is held between them.
static func open_of(id: String) -> float:
	return OPEN_APART if KIND[id] == "apart" else OPEN

## How far apart two people of these sizes stand for it (feet to feet).
static func gap_of(id: String, sa: float, sb: float, age_a: int, head_a: float) -> float:
	match KIND[id]:
		"kiss":
			var y := sb * (HAND_CHILD if age_a == 0 else HAND_GROWN)
			return HAND_FWD * sb + (AnimsCustoms.kiss_z(y / sa, head_a) + 0.004) * sa
		"mid":
			return 0.175 * (sa + sb)
		"pass":
			return 0.17 * (sa + sb)
		"feet":
			return FEET_FWD * sb + (FEET_NEAR + STEP) * sa   # (where they stand first: a step away)
	return (0.25 if id in ["naik", "yi"] else 0.19) * (sa + sb)   # (a bow needs room)

## Touching the feet: how much of the step towards the elder is taken, t seconds into it (0 to 1).
static func stepped(t: float) -> float:
	return Anim.hill(t, 1.9, 2.8, 3.7, 4.5)   # (as they go down, and as they come up)

# ---------- playing ----------

func _play(r: Rite) -> void:
	var ag = g.agents
	r.playing = true
	r.t = 0.0
	r.mover = null
	var an: Array = ANIMS[r.id]
	for k in 2:
		var u: Agents.Unit = r.a if k == 0 else r.b
		if u == null:
			continue
		u.rite = an[k]
		u.at = 0.0
		u.gr = r.secs + 2.0
		u.vel = 0.0
		Chars.look(u.node, null)
		Chars.set_seat(u.node, "")
		if KIND[r.id] != "lalu":
			u.pos = r.pa if k == 0 else r.pb
			u.node.rotation.y = r.ya if k == 0 else r.yb
		ag._place(u)
	set_points(r)
	set_cues(r)
	if ag.sfx != null and r.a.near:
		ag.sfx.play_at("cloth", r.a.node.position, 0.15)
	_tell(r)

## The first time a custom is seen from near, a line says what it is. One at a time: they wait their turn (Notes).
func _tell(r: Rite) -> void:
	if seen.has(r.id) or not (r.why == "saya" or (r.a.near and r.a.seen)):
		return
	seen[r.id] = true
	var text: String = (NOTE[r.id] as Array)[L.lang]
	if r.id == "juadah":
		text = text % [(food(r.food)["name"] as Array)[L.lang]]
	var who := r.a
	g.spot.emit(text, 0, func() -> Vector3:
		return who.node.position if not who.gone and is_instance_valid(who.node) else Vector3.INF)

## Where the hands meet, for the two as they stand.
static func set_points(p: Pair) -> void:
	if p.nb == null:
		return
	var a := p.na.position
	var b := p.nb.position
	var sa := p.na.scale.y
	var sb := p.nb.scale.y
	var e := Vector3(b.x - a.x, 0, b.z - a.z).normalized()
	var gy := (a.y + b.y) * 0.5
	var apart := Vector2(b.x - a.x, b.z - a.z).length()
	match KIND[p.id]:
		"kiss":   # (wide heads keep the two farther apart than they were placed: the elder holds the hand out to meet the other's)
			var more := maxf(0.0, apart - gap_of(p.id, sa, sb, p.age_a, (p.na.get_meta(&"rig") as Anim.Rig).head_s))
			p.m = Vector3(b.x, gy + sb * (HAND_CHILD if p.age_a == 0 else HAND_GROWN), b.z) - e * (HAND_FWD * sb + more)
		"mid":
			p.m = Vector3(a.x, gy + 0.235 * (sa + sb) * 0.5, a.z) + e * (apart * sa / (sa + sb))
		"pass":
			p.m = Vector3(a.x, gy + 0.3 * 0.245 * minf(sa, sb) + 0.7 * 0.215 * maxf(sa, sb), a.z) + e * (apart * sa / (sa + sb))   # (a child holds it up)
		"feet":
			p.f = Vector3(b.x, b.y + 0.014 * sb, b.z) - e * (FEET_FWD * sb)
	if KIND[p.id] != "feet":   # the hands meet a little on the camera's side of the line between the two: there they are seen
		p.m += Vector3(Front.CAM.x, 0, Front.CAM.y) * (TO_CAM * (sa + sb) * 0.5)

## Tells each of the two where the other's hand, head or feet are, in their own space.
static func set_cues(p: Pair) -> void:
	if p.nb == null:
		return
	var ra: Anim.Rig = p.na.get_meta(&"rig")
	var rb: Anim.Rig = p.nb.get_meta(&"rig")
	var ia := p.na.transform.affine_inverse()
	var ib := p.nb.transform.affine_inverse()
	ra.cue2 = Vector3.ZERO
	rb.cue2 = Vector3.ZERO
	match KIND[p.id]:
		"kiss":
			ra.cue = ia * p.m
			rb.cue = ib * p.m
			rb.cue2 = ib * crown(p.na)
		"mid", "pass":
			ra.cue = ia * p.m
			rb.cue = ib * p.m
		"feet":
			ra.cue = ia * chest(p.nb)
			rb.cue = ib * chest(p.na)
			ra.cue2 = ia * p.f
			rb.cue2 = ib * crown(p.na)
		_:
			ra.cue = ia * chest(p.nb)
			rb.cue = ib * chest(p.na)

static func chest(n: Node3D) -> Vector3:
	return n.position + Vector3(0, 0.3 * n.scale.y, 0)

## The top of somebody's head, a little to the front (where a hand is laid on it), as they are posed just now.
static func crown(n: Node3D) -> Vector3:
	var r: Anim.Rig = n.get_meta(&"rig")
	return n.transform * (r.skel.get_bone_global_pose(Anim.B.HEAD) * Vector3(0, r.head_top - Anim.P_NECK.y - 0.03, 0.055))

## The palm of a hand as it is posed just now (side: Anim.L or Anim.R).
static func palm(n: Node3D, side: int) -> Vector3:
	var r: Anim.Rig = n.get_meta(&"rig")
	var s := 1.0 - 2.0 * side
	return n.transform * (r.skel.get_bone_global_pose(Anim.B.HAND_L + side * 3) * Vector3(s * Anim.GRIP.x, Anim.GRIP.y, Anim.GRIP.z))

# ---------- every step ----------

func tick(dt: float) -> void:
	if not rites.is_empty():
		if not calm():
			stop_all()
		for r: Rite in rites.duplicate():
			_step(r, dt)
	_seek_t -= dt
	if _seek_t <= 0.0:
		_seek_t = 1.0
		_seek()

## Still theirs to finish? Not once either has been called away, taken ill, taken in hand, or is gone; nor once
## either is another figure than the one it began with (Agents.relook: grown old in the middle of it, say). What was
## measured for the two as they stood is not theirs any more, and the figure it was measured on is no more.
func _holds(r: Rite, u: Agents.Unit, other: Agents.Unit) -> bool:
	return not u.gone and not u.dead and is_instance_valid(u.node) and u.node == (r.na if u == r.a else r.nb) and u.node.visible \
		and u.director == null and not u.held and u.ill <= 0.0 and not u.lying and not u.fighter and u.gr > 0.0 and u.gm == other and u.rite != ""

func _step(r: Rite, dt: float) -> void:
	var ag = g.agents
	if not _holds(r, r.a, r.b) or (r.b != null and not _holds(r, r.b, r.a)):
		if OS.is_debug_build() and not _holds(r, r.a, r.b):
			var u := r.a
			broke = "%s: gone %s vis %s dir %s held %s ill %s lying %s fighter %s gr %.2f gm %s rite %s state %s" % [r.id, u.gone, is_instance_valid(u.node) and u.node.visible, u.director != null, u.held, u.ill, u.lying, u.fighter, u.gr, u.gm == r.b, u.rite, u.state]
		_end(r, false)
		return
	r.t += dt
	if not r.playing:
		var u := r.mover
		var to := r.pa if u == r.a else r.pb
		var d := to - u.pos
		var far := d.length()
		var pace := (0.85 if u.age == 0 else (0.5 if u.age == 2 else 0.75)) * dt
		if far <= pace or far < 0.015:
			_play(r)
			return
		if r.t > COME:
			_end(r, false)
			return
		u.pos += d / far * pace
		u.rite = "walk"
		u.node.rotation.y = lerp_angle(u.node.rotation.y, atan2(d.x, d.y), 1.0 - exp(-dt * 10.0))
		ag._place(u)
		for x: Agents.Unit in [r.a, r.b]:
			x.gr = COME + r.secs + 2.0
			x.off = Vector2.ZERO
		return
	if r.t >= r.secs:
		count[r.id] = int(count.get(r.id, 0)) + 1
		_end(r, true)
		return
	if KIND[r.id] == "lalu":
		var x := r.a
		var to := x.pos + r.dir * 0.42 * dt
		if ag._room_at(to):
			x.pos = to
		x.node.rotation.y = atan2(r.dir.x, r.dir.y)
		x.off = Vector2.ZERO
		x.gr = r.secs - r.t + 2.0
		ag._place(x)
		var y := r.b
		var d := x.pos - y.pos
		y.node.rotation.y = lerp_angle(y.node.rotation.y, atan2(d.x, d.y), 1.0 - exp(-dt * 6.0))
		y.gr = x.gr
		y.off = Vector2.ZERO
		(y.node.get_meta(&"rig") as Anim.Rig).cue = y.node.transform.affine_inverse() * chest(x.node)
		return
	for k in 2:
		var u: Agents.Unit = r.a if k == 0 else r.b
		if u == null:
			continue
		u.pos = r.pa if k == 0 else r.pb
		if k == 0 and KIND[r.id] == "feet":   # the step up to the elder's feet and back
			u.pos += (r.pb - r.pa).normalized() * (STEP * u.node.scale.y * stepped(r.t))
		u.node.rotation.y = r.ya if k == 0 else r.yb
		u.off = Vector2.ZERO
		u.vel = 0.0
		u.gr = r.secs - r.t + 2.0
		ag._place(u)
	set_points(r)   # (by where they are seen to stand: ElbowRoom)
	set_cues(r)

## Poses the two as they are at this moment whatever the camera sees (checks and review pictures).
func pose_now(r: Rite) -> void:
	for pass_ in 2:   # (the hand on the head follows the head: once more, now that it is where it will be)
		for u: Agents.Unit in [r.a, r.b]:
			if u != null:
				Chars.pose_lod(u.node, u.rite, u.at, 0)
		set_cues(r)

func _end(r: Rite, _done: bool) -> void:
	rites.erase(r)
	for k in 2:
		var u: Agents.Unit = r.a if k == 0 else r.b
		var other: Agents.Unit = r.b if k == 0 else r.a
		if u == null or u.gone or not is_instance_valid(u.node):
			continue
		var rg: Anim.Rig = u.node.get_meta(&"rig")
		rg.cue = Vector3.ZERO
		rg.cue2 = Vector3.ZERO
		if u.rite != "":
			u.rite = ""
			u.worn = "-"   # (dressed afresh for whatever comes next)
			if u.gm == other:
				u.gr = 0.0
				u.gm = null

## Asked by Agents.take: this one is wanted for something else, so the custom they are in is left and both are free.
func let_go(u: Agents.Unit) -> void:
	if u.rite != "":
		var r := in_rite(u)
		if r != null:
			_end(r, false)

## Everybody is let go at once (a storm breaks, raiders land, another kampung is loaded).
func stop_all() -> void:
	for r: Rite in rites.duplicate():
		_end(r, false)
