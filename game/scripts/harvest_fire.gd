class_name HarvestFire
extends RefCounted
## THE FIRE ON THE EVENING OF THE HARVEST: Kaamatan and Gawai end round a wood fire and not under fireworks, which came
## to both from other people's feasts. One story of a good hundred seconds (Staged.Tale):
##   a young man lights the wood with a brand; it catches, the faces grow warm; an old one sits down and tells, the
##   children listen, laugh and clap; twice a log is laid on and the sparks go up; guests come and hold out their hands.
## The side the player looks in from stays open. In the rain it burns low and smokes. For show only.

const FIRE := Vector2(1.5, 1.45)
const LIT := 6.0
const LOGS := [34.0, 66.0]            # seconds at which a log is laid on
const STACK := Vector2(0.55, 2.35)    # where the wood lies

static func evening(f: Festival, comm: String) -> Festival.Act:
	var a := Round.new()
	a.f = f
	a.v = f.open_ground(3, 3, f.hall_gate() + Vector2(2, 2), "bonfire")
	a.comms = [comm]
	a.dress = comm
	a.solid = [[FIRE, 0.3], [STACK, 0.22]]
	a.keep = [[FIRE, 0.7], [FIRE + Vector2(0.55, 0.55), 0.5], [STACK, 0.35]]
	var man := FIRE + Vector2(-0.36, 0.2)
	var look := {"look": Vector3(FIRE.x, 0.2, FIRE.y)}
	a.marks = [_who("man", man, {"fem": 0, "must": true}), _who("elder", FIRE + Vector2(-0.12, -0.62), {"old": true}), _who("kid1", FIRE + Vector2(0.3, -0.56), {"who": "kid"}), _who("kid2", FIRE + Vector2(-0.52, -0.38), {"who": "kid"}),
		_who("woman", FIRE + Vector2(0.62, -0.28), {"fem": 1}), _who("guest", FIRE + Vector2(-0.7, -0.02), {"who": "guest"})]
	if not Prefs.low:
		a.marks.append(_who("guest2", FIRE + Vector2(0.72, 0.1), {"who": "guest"}))
		a.marks.append(_who("aunt", FIRE + Vector2(0.62, -0.72), {"fem": 1}))
	var by := STACK + Vector2(0.28, -0.12)
	var turn := _toward(man, FIRE)
	var fetch := _toward(by, STACK)
	a.score = {
		"man": [[0.0, "row_pass", {"to": man, "a": turn}], [LIT + 4.0, "mat_warm", {"to": FIRE + Vector2(-0.44, 0.24), "a": turn}], [LOGS[0] - 6.0, "row_pass", {"to": by, "a": fetch}], [LOGS[0] - 2.4, "row_pass", {"to": man, "a": turn, "speed": 0.6}],
			[LOGS[0] + 1.6, "mat_dust", {"a": turn}], [LOGS[0] + 4.0, "mat_warm", {"to": FIRE + Vector2(-0.44, 0.24), "a": turn}], [LOGS[1] - 6.0, "row_pass", {"to": by, "a": fetch}], [LOGS[1] - 2.4, "row_pass", {"to": man, "a": turn, "speed": 0.6}], [LOGS[1] + 1.6, "mat_dust", {"a": turn}],
			[LOGS[1] + 4.0, "laugh", {"to": FIRE + Vector2(-0.44, 0.24), "a": turn}], [LOGS[1] + 9.0, "mat_warm"]],
		"elder": [[0.0, "listen", look], [LIT + 6.0, "mat_warm", look], [18.0, "talk", {"seat": "floor", "a": 0.2}], [48.0, "laugh", {"seat": "floor"}], [52.0, "talk", {"seat": "floor", "a": -0.3}], [84.0, "clap", {"seat": "floor", "a": 0.1}]],
		"kid1": [[0.0, "point", look], [LIT + 2.0, "cheer", look], [LIT + 6.0, "mat_warm", look], [20.0, "listen", {"seat": "floor", "a": -0.9}], [49.0, "laugh", {"seat": "floor"}], [53.0, "listen", {"seat": "floor", "a": -0.7}], [83.0, "clap", {"seat": "floor", "a": -0.3}]],
		"kid2": [[0.0, "listen", look], [LIT + 2.6, "clap", look], [LIT + 7.0, "mat_warm", look], [21.5, "listen", {"seat": "floor", "a": 1.5}], [48.6, "laugh", {"seat": "floor"}], [54.0, "listen", {"seat": "floor", "a": 1.4}], [85.0, "clap", {"seat": "floor", "a": 1.0}]],
		"woman": [[0.0, "talk"], [LIT + 5.0, "mat_warm", look], [30.0, "listen", {"a": -1.2}], [49.4, "laugh"], [57.0, "mat_warm", look], [86.0, "clap"]],
		"guest": [[0.0, "listen", look], [LIT + 9.0, "mat_warm", look], [37.0, "talk", {"a": 0.9}], [50.0, "laugh"], [56.0, "mat_warm", look], [88.0, "clap"]],
		"guest2": [[0.0, "listen", look], [LIT + 11.0, "mat_warm", look], [40.0, "listen", {"a": -1.8}], [49.0, "laugh"], [60.0, "talk", {"a": -2.6}], [70.0, "mat_warm", look]],
		"aunt": [[0.0, "listen", look], [LIT + 8.0, "talk", {"a": 0.3}], [26.0, "mat_warm", look], [50.4, "laugh"], [58.0, "listen", look], [84.5, "clap"]]}
	return Festival.about(a, "harvest_fire")

static func _toward(a: Vector2, b: Vector2) -> float:
	return atan2(b.x - a.x, b.y - a.y)

static func _who(role: String, at: Vector2, more := {}) -> Dictionary:
	var d := {"role": role, "own": true}
	d.merge(more, true)
	return FestActs.m(at.x, at.y, _toward(at, FIRE), "listen", d)

class Round extends Staged.Tale:
	var fire: Staged.Fire
	var brand: MeshInstance3D
	var logs: Array = []
	var _held := {}            # number of the log -> how far it is still in the hands
	func _init() -> void:
		length = 118.0
		ends = 0.645
	func build() -> void:
		fire = put(Staged.Fire.new(0.24, 0.52, ModelsMat.mesh("pyre"), 11, 0.04, 0.2), FIRE.x, FIRE.y)
		thing(ModelsMat.mesh("woodpile"), STACK.x, STACK.y, 0.5)
		brand = put(MeshInstance3D.new(), 0, 0)
		brand.mesh = ModelsMat.mesh("brand")
		for k in LOGS.size():
			var l: MeshInstance3D = put(MeshInstance3D.new(), 0, 0)
			l.mesh = ModelsMat.mesh("billet")
			l.visible = false
			logs.append(l)
		var at := v.at(FIRE.x, FIRE.y)
		mid = Vector3(at.x, 0, at.y)
	func stage(c: float, dt: float) -> void:
		if not is_instance_valid(fire):
			return
		fire.rain = f.g.sky.rain_strength
		fire.night = f.g.sky.night
		fire.course(c, LIT - 1.6, LIT + 7.0, 104.0, 122.0, 300.0, dt)
		var ring := 0.3 * lerpf(0.35, 1.0, smoothstep(LIT + 6.0, 80.0, c))   # (the ash spreads little by little)
		fire._ash.scale = Vector3(ring, fire._ash.scale.y, ring)
		var man := part("man")
		var free: bool = man != null and man.anim == "row_pass" and man.mode == Festival.AT
		# the brand goes in under the wood and stays there
		var at := world(FIRE.x - 0.1, 0.05, FIRE.y + 0.055)
		_carry(brand, c, LIT - 2.6, LIT - 1.4, LIT + 0.8, at, free, man)
		brand.visible = c < LIT + 5.0 and man != null
		for k in LOGS.size():
			var on: float = LOGS[k]
			var l: MeshInstance3D = logs[k]
			l.visible = c > on - 4.6 and c < on + 26.0 and man != null
			if not l.visible:
				continue
			var to := world(FIRE.x - 0.085 + 0.05 * k, 0.15, FIRE.y + 0.07)
			if c < on - 2.4:   # taken from the stack
				_carry(l, c, -99.0, -98.0, on + 9.0, to, free, man, world(STACK.x + 0.03, 0.1, STACK.y - 0.03), smoothstep(on - 4.4, on - 3.4, c))
			else:
				_carry(l, c, on - 0.6, on + 0.35, on + 1.0, to, free, man)
			if c > on + 1.0:   # it burns away
				l.scale = Vector3.ONE * lerpf(1.0, 0.35, smoothstep(on + 6.0, on + 25.0, c))
			once("log%d" % k, on + 0.4, func() -> void:
				fire.flare = 0.9
				cry("ember_hiss", 0.35))
		once("light", LIT - 1.2, func() -> void: cry("ember_hiss", 0.4))
	## A thing in both hands of the man: from the chest (second a) down to its place (b); at `off` he has let go of it.
	func _carry(n: MeshInstance3D, c: float, a: float, b: float, off: float, to: Vector3, free: bool, man: Festival.Part, from := Vector3.INF, up := 1.0) -> void:
		if man == null:
			return
		var chest: Vector3 = man.u.node.transform * Vector3(0.0, 0.235, 0.15)
		var at := chest.lerp(to, smoothstep(a, b, c)) if from == Vector3.INF else from.lerp(chest, up)
		n.position = at
		n.rotation.y = lerp_angle(man.u.node.rotation.y, v.rot + 0.9, smoothstep(a, b, c) if from == Vector3.INF else 0.0)
		if c < off + 0.5:
			var w := 1.0 - smoothstep(off - 0.5, off + 0.4, c)
			if free:
				aim("man", at, w, 0.0)
			elif man.mode == Festival.GO:   # (on the way it is held before the chest)
				n.position = chest
