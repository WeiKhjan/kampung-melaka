class_name ClothScene
extends RefCounted
## What moves at the Weaving House and the Dye Yard as a batch goes through (Bld.prog 0..1), so that what is there
## follows what the workers are doing (their routines take the same steps: Life.STAGES, Life.WORK).
##
##   House   yarn    fibre is rolled and spun; the loom stands with bare threads
##           weave   the cloth grows on the loom from the weaver's lap toward the post, until it is cut off
##           thread  once a Harbour stands, hanks of bright ship thread hang on the rail under the eaves; every batch
##                   uses one or two, and a weaver fetches more from the jetty when a ship is in (Agents: "to_ship")
##   Yard    stir    the last batch's cloths are taken down, dry, one after another
##           lift    blue ones come from the indigo jar ...
##           hang    ... and the lines fill with colour, cloth by cloth, until all of them hang
##
## The pieces hang on the building's own node (as its pile does), so they move, turn and go with it. They are a handful
## of small meshes, each made once and shared; nothing is made anew while the work goes on.
##
## The wheel turns in the spinner's own hand and a cloth is unfolded by whoever hangs it: while somebody does that, the
## standing piece in that place is not drawn (`at_it`).

const NAME := "ClothScene"
const LOOK := 0.2             # how often it is looked up who does what (seconds)
const GROWN := 0.03           # the cloth on the loom when it is begun ...
const S_YARN := 0.2           # ... from here on (Life.STAGES says the same)
const S_STIR := 0.22          # the yard: the old cloths are down by here ...
const S_LIFT := 0.6           # ... the new ones are hung mostly from here
const HANG_AT := 1            # the place on the front line at which the routines hang (its neighbour for the other worker)
const HANK_USE := 1           # hanks a batch uses
const HANK_LOW := 2           # what always hangs there while a Harbour stands: enough to see that ship thread is woven

## The pieces of one building: made when first asked for (and again after its node has been made anew).
static func parts(b: Game.Bld) -> Dictionary:
	if b.node.has_meta(NAME):
		return b.node.get_meta(NAME)
	var d := {"was": b.prog, "t": 0.0, "at": []}
	var root := Node3D.new()
	root.name = NAME
	b.node.add_child(root)
	d["root"] = root
	if b.id == "tenun":
		var lie := Basis(Vector3.RIGHT, -atan2(ModelsCloth.WARP.y - ModelsCloth.BREAST.y, ModelsCloth.WARP.z - ModelsCloth.BREAST.z))
		d["lie"] = ModelsCloth.weave_frame() * Transform3D(lie, ModelsCloth.BREAST)
		d["web"] = _piece(root, "cloth_web")
		d["beam"] = _piece(root, "cloth_beam")
		var wheel := _piece(root, "cloth_wheel")
		wheel.transform = ModelsCloth.spin_frame() * Transform3D(Basis.IDENTITY, ModelsCloth.HUB)
		d["wheel"] = wheel
		var hanks: Array[MeshInstance3D] = []
		for k in ModelsCloth.HANKS:
			var h := _piece(root, "cloth_hank%d" % (k % 4))
			h.position = hank_at(k)
			h.visible = false
			hanks.append(h)
		d["hanks"] = hanks
	else:
		var hung: Array[MeshInstance3D] = []
		for k in ModelsCloth.CLOTHS * 2:
			var c := _piece(root, "cloth_hung%d" % pattern_at(k))
			c.position = cloth_at(k)
			hung.append(c)
		d["hung"] = hung
	b.node.set_meta(NAME, d)
	return d

static func _piece(root: Node3D, id: String) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = Models.mesh(id)
	root.add_child(mi)
	return mi

## Where hank k of ship thread hangs: from the right end of the rail toward the middle (the kampung's own yarn is at the left).
static func hank_at(k: int) -> Vector3:
	return ModelsCloth.RAIL + Vector3(ModelsCloth.RAIL_LEN * 0.5 - 0.05 - 0.078 * k, 0.0, 0.1)

## Cloth k: the first four on the front line, the others on the line behind.
static func cloth_at(k: int) -> Vector3:
	return ModelsCloth.on_line(k / ModelsCloth.CLOTHS, k % ModelsCloth.CLOTHS)

static func pattern_at(k: int) -> int:
	return [0, 1, 7, 2, 6, 3, 4, 5][k]

## Hung in this order as the batch goes on: the lines fill from both ends, the routine's own places when it comes to them.
const ORDER := [4, 7, 0, 5, 3, 6, 2, 1]

## How many cloths hang at this point of the batch, and whether they are still the last batch's.
static func hung_at(p: float) -> int:
	var n := ModelsCloth.CLOTHS * 2
	if p <= 0.0:
		return n
	if p < S_STIR:
		return clampi(floori(n * (1.0 - p / (S_STIR * 0.9)) + 0.5), 0, n)
	return clampi(floori(n * (p - S_STIR) / (0.97 - S_STIR)), 0, n)

## Does cloth k hang at this point of the batch?
static func hangs(k: int, p: float) -> bool:
	return ORDER.find(k) < hung_at(p)

## How long the cloth on the loom is at this point of the batch.
static func woven_at(p: float) -> float:
	return GROWN + (ModelsCloth.WEB_MAX - GROWN) * clampf((p - S_YARN) / (1.0 - S_YARN), 0.0, 1.0)

## How many hanks of ship thread hang on the rail: none before there is a Harbour.
static func hanks_of(g: Game, b: Game.Bld) -> int:
	if g.run != null or not D.BETTER.has(b.id) or g.find(str(D.BETTER[b.id]["needs"])) == null:
		return 0
	return clampi(int(b.node.get_meta(&"hanks", HANK_LOW + 1)), HANK_LOW, ModelsCloth.HANKS) if b.node != null else 0

## A weaver has come home from the jetty: the rail is full again.
static func hanks_home(b: Game.Bld) -> void:
	if b.node != null and is_instance_valid(b.node):
		b.node.set_meta(&"hanks", ModelsCloth.HANKS)

## Who works here and does what, looked up a few times a second: [the units at work in this building].
static func _look(g: Game, b: Game.Bld) -> Array:
	var l: Array = []
	if g.agents != null:
		for u in g.agents.folk:
			if u.work == b and u.state == "work" and not u.walking:
				l.append(u)
	return l

static func at_it(d: Dictionary, anim: String) -> Agents.Unit:
	for u: Agents.Unit in d["at"]:
		if u.anim == anim and not u.walking and u.state == "work":
			return u
	return null

# ---------- thread from the ships ----------

const LAST_CALL := 70.0       # not later than this in a ship's stay (she lies there about 80 s): the walk is for a ship that is seen
const QUAY := Vector2(1.5, 2.55)   # where on the jetty the hanks are handed over (in the Harbour's plan)

## Does this weaver set off for the jetty now? Once for every ship, one of them, whoever is not at the loom if there are
## two. Nothing is paid and nothing waits for it: the work is counted on as if they sat there (Agents, state "work").
static func sets_off(a: Agents, u: Agents.Unit, b: Game.Bld) -> bool:
	var g := a.g
	if g.run != null or g.ship.is_empty() or b.node == null or not is_instance_valid(b.node) or b.prog <= 0.0:
		return false
	if not g.ship.get("docked", false) or float(g.ship["t"]) > LAST_CALL or (b.workers > 1 and u.anim == "weave_strap") or u.walking:
		return false
	if b.node.has_meta(&"thread_of") and is_same(b.node.get_meta(&"thread_of"), g.ship):
		return false
	var pel := g.find(str(D.BETTER[b.id]["needs"]))
	if pel == null:
		return false
	b.node.set_meta(&"thread_of", g.ship)
	u.state = "thread_go"
	u.beat = null
	u.walking = false
	u.lift = 0.0
	u.speed = D.WALK
	a.go(u, g.door(pel))
	return true

## The walk: to the Harbour's door, out onto the jetty, the hanks taken up, and home with them.
static func errand(a: Agents, u: Agents.Unit, b: Game.Bld, dt: float) -> void:
	var g := a.g
	b.active += 1
	b.eff += a._pace(u)
	u.anim = "walk"
	var pel := g.find(str(D.BETTER[b.id]["needs"]))
	if pel == null and u.state != "thread_home":
		u.state = "to_work"
		a.go(u, g.door(b))
		return
	match u.state:
		"thread_go":
			if a.step(u, dt):
				u.state = "thread_quay"
				u.path = a.indoors(pel, u.pos, a._world(pel, QUAY.x, QUAY.y))
				u.pi = 0
		"thread_quay":
			if a.step(u, dt):
				u.state = "thread_off"
				u.pause = 0.9
				u.pack = Cargo.pack("hanks", 1 if u.fem else 0, 1)
				u.pack_own = false
				u.bear = Cargo.bear(u.pack)
				u.path = a.indoors(pel, u.pos, g.door(pel))
				u.pi = 0
		"thread_off":
			if u.pause > 0.0:
				u.pause -= dt
				u.anim = "lift_up"
				return
			u.anim = u.bear
			if a.step(u, dt):
				u.state = "thread_home"
				a.go(u, g.door(b))
		"thread_home":
			u.anim = u.bear
			if a.step(u, dt):
				hanks_home(b)
				u.state = "idle"
				u.pause = 0.5
				u.timer = 0.5

## Once every step of the game, for every building of the cloth chain (Game._tick).
static func update(g: Game, b: Game.Bld, dt: float) -> void:
	if b.id == Later.of("cloth_stall").ID:   # (nothing is made there: what lies on it is what it has)
		g.stall.show(b)
		return
	if b.id == "pondok_serat" or b.node == null or not is_instance_valid(b.node):
		return
	var d := parts(b)
	var p := b.prog
	var was: float = d["was"]
	d["was"] = p
	d["t"] -= dt
	if d["t"] <= 0.0:
		d["t"] = LOOK
		d["at"] = _look(g, b)
	if b.id == "tenun":
		_house(g, b, d, p, was)
	else:
		_yard(d, p)

static func _house(g: Game, b: Game.Bld, d: Dictionary, p: float, was: float) -> void:
	var ln := woven_at(p)
	var lie: Transform3D = d["lie"]
	(d["web"] as MeshInstance3D).transform = lie * Transform3D(Basis.from_scale(Vector3(1, 1, ln)), Vector3(0, 0.002, 0.0))
	(d["beam"] as MeshInstance3D).transform = Transform3D(lie.basis, lie.origin)
	(d["wheel"] as MeshInstance3D).visible = at_it(d, "spin_wheel") == null
	var w := at_it(d, "weave_strap")
	if w != null and w.node != null:   # the stick beats at the edge of the cloth, wherever that is by now
		Chars.set_cue(w.node, Vector3(ln, 0, 0))
	if was > 0.5 and p < was - 0.3 and hanks_of(g, b) > HANK_LOW:   # a batch is done
		b.node.set_meta(&"hanks", hanks_of(g, b) - HANK_USE)
	var n := hanks_of(g, b)
	var hanks: Array[MeshInstance3D] = d["hanks"]
	for k in hanks.size():
		hanks[k].visible = k < n

static func _yard(d: Dictionary, p: float) -> void:
	var busy := -1
	var u := at_it(d, "hang_dyed")
	if u != null and u.beat != null and u.node != null:   # the place that somebody is hanging a cloth at just now
		busy = clampi(roundi((u.beat.x - cloth_at(0).x) / (cloth_at(1).x - cloth_at(0).x)), 0, ModelsCloth.CLOTHS - 1)
		Chars.set_cue(u.node, Vector3(1.0 + AnimsCloth.HANGS.find(pattern_at(busy)), 0, 0))
	var hung: Array[MeshInstance3D] = d["hung"]
	for k in hung.size():
		hung[k].visible = hangs(k, p) and k != busy
