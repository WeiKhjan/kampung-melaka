class_name ArmourScene
extends RefCounted
## What is seen of the warriors' armour (the rules are Armour's): what moves at the Armourer's Shed, what a warrior wears
## and holds just now, armour day, and the cuirass that falls away.
##
##   the shed     the hide on its frame grows pale under the scraper, the cuirass on the post jumps under the mallet and is
##                turned with the fitter's own hands. Off the post while it is being tied onto a warrior.
##   hold         cloth, hide armour or coat; the shield on the left arm on watch and in a fight, slung on the back else.
##                The wounded are in cloth. Nobody but the kampung's own warriors is dressed here: those of a feast, a
##                bridegroom and the performers of silat are figures of their own and stay in cloth.
##   Fit          armour day: a set is ready, a warrior walks to the shed, stands by the post with the arms out while the
##                armourer ties the lacing down the side, and walks back wearing it. A picture of what the rules do anyway:
##                if something comes between, the warrior has it on at once. No luck of the game is drawn for it.
##
## In a Cabaran run there is nothing of this.

const NAME := "ArmourScene"
const GEAR := &"gear"              # on a figure: what was last put on it (see hold)
const S_SCRAPE := 0.4              # the batch: the hide is scraped up to here, laced up to the next (Life.STAGES says the same)
const S_LACE := 0.75
const HIDES := 5                   # how many looks the hide on the frame has, from raw to clean
const OFFER := 2.0                 # armour day: the cuirass is held out ...
const TIE := 9.6                   # ... and tied (three rounds of the lacing)
const LATE := 75.0                 # nobody at the shed for so long: the warrior puts it on alone
const PACE := 1.3
const FALLEN := 3.6                # seconds a spent cuirass lies on the ground

# ---------- the shed ----------

## Which look the hide on the frame has at this point of the batch.
static func hide_at(p: float) -> int:
	return clampi(int(p / S_SCRAPE * (HIDES - 0.01)), 0, HIDES - 1)

static func parts(b: Game.Bld) -> Dictionary:
	if b.node.has_meta(NAME):
		return b.node.get_meta(NAME)
	var root := Node3D.new()
	root.name = NAME
	b.node.add_child(root)
	var hide := MeshInstance3D.new()
	hide.transform = Transform3D(Basis(Vector3.UP, deg_to_rad(ModelsArmour.SCRAPE_F)), ModelsArmour.SCRAPE_AT) * AnimsArmour.frame_local()
	root.add_child(hide)
	var cui := MeshInstance3D.new()
	cui.mesh = Models.mesh("zirah_cuirass")
	cui.position = ModelsArmour.POST + Vector3(0, ModelsArmour.CUIRASS_Y, 0)
	cui.rotation.y = _rest()
	root.add_child(cui)
	var d := {"hide": hide, "cui": cui, "look": -1, "gone": false, "who": null, "seek": 0.0}
	b.node.set_meta(NAME, d)
	return d

## How the cuirass stands on its post when nobody turns it (as AnimsArmour has it before the fitter).
static func _rest() -> float:
	return deg_to_rad(90.0) + PI

## Once every step of the game for every Armourer's Shed (Game._step; never in a Cabaran run).
static func update(g: Game, b: Game.Bld, dt: float) -> void:
	if b.node == null or not is_instance_valid(b.node):
		return
	var d := parts(b)
	var look := hide_at(b.prog)
	if look != int(d["look"]):
		d["look"] = look
		(d["hide"] as MeshInstance3D).mesh = Models.mesh("zirah_hide%d" % look)
	var cui: MeshInstance3D = d["cui"]
	if d["gone"] and b.prog > S_LACE and b.eff > 0.0:
		d["gone"] = false   # (the next one is put together)
	cui.visible = not d["gone"]
	# the hands on it
	var u: Agents.Unit = d["who"]
	if u != null and not _fits(u, b):
		u = null
	if u == null:
		d["seek"] = float(d["seek"]) - dt
		if float(d["seek"]) <= 0.0:
			d["seek"] = 0.5
			for o in g.agents.folk:
				if _fits(o, b):
					u = o
					break
	d["who"] = u
	var a := _rest()
	if u != null:
		var ph := (u.node.get_meta(&"rig") as Anim.Rig).ph
		a += AnimsArmour.turned(ph) + AnimsArmour.jolt(ph) * 0.045
	cui.rotation.y = a

static func _fits(u: Agents.Unit, b: Game.Bld) -> bool:
	return u.work == b and u.anim == "fit_cuirass" and is_instance_valid(u.node) and u.node.has_meta(&"rig")

# ---------- what a warrior wears and holds ----------

## After a warrior has done their step and before the picture of the wounded (Agents.tick). One who never wore armour is
## left exactly as they were.
static func hold(a: Agents, u: Agents.Unit) -> void:
	var was: int = u.node.get_meta(GEAR, 0)
	if u.gear == 0 and was == 0:
		return
	var hurt := u.state == "recover" or u.rest != null
	var gear := 0 if hurt else u.gear
	var up := 0       # the shield: 0 none, 1 on the back, 2 on the arm
	var hand := 0     # the right hand: 0 as Agents.sync has it, 1 the watch's spear, 2 the lance, 3 empty, 4 left alone
	if hurt:
		hand = 4
	elif gear > 0:
		up = 1
		hand = 2 if gear == 2 else 0
		match u.state:
			"fight", "back":
				up = 2
			"watch":
				hand = gear
				if u.pi >= u.path.size():
					up = 2
					if u.anim in ["idle", "look_up", "listen"]:
						u.anim = "watch_shield"
			"drill":
				hand = 0
			"fit":
				if u.anim != "walk":
					up = 0
					hand = 3
	var key := 1 + gear + 10 * up + 100 * hand + (1000 * u.hurt if hurt else 0)
	if gear == 0 and not hurt:
		key = 0
	if key == was:
		return
	u.node.set_meta(GEAR, key)
	a._reskin(u, Armour.KINDS[gear])
	var shield := "utar" if gear == 2 else "perisai"
	Chars.set_item(u.node, "l", shield if up == 2 else "")
	Chars.set_item(u.node, "back", shield + "_back" if up == 1 else ("sling" if hurt and u.hurt & Wounded.SLING else ""))
	if hand != 4:
		Chars.set_item(u.node, "r", ["" if a.guards.find(u) < a.g.armed else "staff", "spear", "lembing_panjang", "none"][hand])

## The set is spent: the cuirass drops from the shoulders, lies a moment and is gone.
static func fall(a: Agents, u: Agents.Unit) -> Node3D:
	if not is_instance_valid(u.node) or not u.node.is_inside_tree():
		return null
	var n := MeshInstance3D.new()
	n.mesh = Models.mesh("zirah_cuirass")
	a.add_child(n)
	var s := u.node.scale.x
	n.scale = Vector3.ONE * s
	n.rotation.y = u.node.rotation.y
	n.position = u.node.position + Vector3(0, 0.184 * s, 0)
	var way := Vector2(sin(n.rotation.y - 1.9), cos(n.rotation.y - 1.9)) * 0.24
	var at := u.pos + way
	var land := Vector3(at.x, a.ground_y(at) + 0.055, at.y)
	var top := n.position.lerp(land, 0.4) + Vector3(0, 0.1, 0)
	var tw := n.create_tween()
	tw.tween_property(n, "position", top, 0.16).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	tw.parallel().tween_property(n, "rotation:z", 0.7, 0.16)
	tw.tween_property(n, "position", land, 0.24).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	tw.parallel().tween_property(n, "rotation:x", 1.35, 0.24)
	tw.tween_interval(FALLEN)
	tw.tween_property(n, "scale", Vector3.ONE * 0.01, 0.4)
	tw.tween_callback(n.queue_free)
	return n

# ---------- armour day ----------

class Fit:
	var u: Agents.Unit       # the warrior
	var b: Game.Bld          # the shed
	var who: Agents.Unit     # the armourer who ties it on
	var step := 0            # 0 on the way there, 1 waiting by the post, 2 held out, 3 tied
	var t := 0.0             # seconds of the present step
	var all := 0.0           # ... and of the whole

## The shed that fits warriors: one with somebody in it.
static func shed(g: Game) -> Game.Bld:
	for b in g.blds:
		if b.id == "zirah" and b.workers > 0 and b.node != null and is_instance_valid(b.node) and not g.works.busy(b):
			return b
	return null

## Is this warrior free to go: on their feet, nothing at hand but watch and drill, nobody attacking, and it is day?
static func may_go(a: Agents, u: Agents.Unit) -> bool:
	return a.foes.is_empty() and u.gr <= 0.0 and u.director == null and not u.held and u.rest == null and u.state in ["idle", "walk", "watch", "drill", "return"]

static func begin(a: Agents, u: Agents.Unit, b: Game.Bld) -> Fit:
	var f := Fit.new()
	f.u = u
	f.b = b
	u.state = "fit"
	u.clocked = false
	u.speed = PACE
	a.go(u, a.g.door(b))
	var at := a._world(b, ModelsArmour.STAND_AT.x, ModelsArmour.STAND_AT.z)
	u.path.append_array(a.indoors(b, u.path[u.path.size() - 1] if u.path.size() > 0 else u.pos, at))
	return f

## One step of it, instead of the warrior's own (Agents._guard). False: it is over, or something has come between.
static func lead(a: Agents, f: Fit, dt: float) -> bool:
	var u := f.u
	var b := f.b
	f.t += dt
	f.all += dt
	if f.step == 0:
		u.anim = "walk"
		u.speed = PACE
		if a.step(u, dt):
			_next(f)
		return f.all < LATE
	a._face(u, a._dir(b, deg_to_rad(45.0)), dt)
	if f.who != null and not _at_hand(f.who, b):
		f.who = null
	match f.step:
		1:
			u.anim = "idle"
			if f.who == null:
				for o in a.folk:
					if _at_hand(o, b):
						f.who = o
						break
				if f.who == null:
					return f.all < LATE
			if _called(a, f, "offer_cuirass %.1f 1.655,1.565 f315" % (OFFER + 0.4)):
				parts(b)["gone"] = true
				_next(f)
		2:
			u.anim = "be_fitted"
			if f.who != null:
				_called(a, f, "offer_cuirass %.1f 1.655,1.565 f315" % (OFFER + 0.4))
			if f.t >= OFFER:
				a.g.armour.put_on(u)
				a.g.sound.emit("cloth", Vector3(u.pos.x, 0.3, u.pos.y))
				_next(f)
		3:
			u.anim = "be_fitted"
			if f.who != null:
				_called(a, f, "tie_armour %.1f 1.655,1.565 f315" % TIE)
			if f.t >= TIE:
				return false
	return true

static func _next(f: Fit) -> void:
	f.step += 1
	f.t = 0.0

## Somebody at work in the shed itself (not off with a load).
static func _at_hand(o: Agents.Unit, b: Game.Bld) -> bool:
	return o.work == b and o.state == "work" and not o.lying and is_instance_valid(o.node)

## The armourer leaves what they are at and does this; true once they stand there and do it. (Set by hand and not by
## Agents._start_beat, which draws on the game's luck for the length of a beat.)
static func _called(a: Agents, f: Fit, line: String) -> bool:
	var o := f.who
	var q := Life.chore([line], 0)
	if o.beat != q:
		o.beat = q
		o.perch_y = q.y
		o.bt = q.secs
		o.face = a._dir(f.b, q.face)
		var p := a._world(f.b, q.x, q.z)
		o.walking = p.distance_squared_to(o.pos) > 0.006
		if o.walking:
			o.path = a.indoors(f.b, o.pos, p)
			o.pi = 0
	return not o.walking and o.anim == q.anim

## Afterwards: the warrior goes home to the arena, the armourer back to the work.
static func done(a: Agents, f: Fit) -> void:
	if f.who != null and _at_hand(f.who, f.b) and f.who.beat != null and f.who.beat.anim in ["offer_cuirass", "tie_armour"]:
		f.who.bt = 0.0
	if f.u.state == "fit":
		f.u.state = "return"
		f.u.path = PackedVector2Array()
		f.u.pi = 0
		if f.u.work != null:
			a.go(f.u, a.g.door(f.u.work))
