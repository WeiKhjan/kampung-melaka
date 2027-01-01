class_name Burial
extends RefCounted
## The laying to rest at a funeral (入土), between the arrival at the grave and the prayers there (Events.rite). It is
## only watched: nothing is asked of the player and nothing is gained. About half a minute, slow, and nothing of a
## body is seen: what goes into the earth is a form under a white cloth, a covered coffin, a lidded jar, a pot tied
## up in cloth (ModelsBurial).
##
## THE GRAVE. Events.graves holds the grave from the moment the rite begins, and that entry is all a save knows: a
## game closed in the middle opens again with the finished grave and the prayers, not with a second burial. While
## the burial is seen, the finished grave is only kept out of sight (Events._show asks hides()), and everything
## shown in its place (the open grave, the heap of earth, the mound) hangs on one node among the props of the rite's
## own act. So whatever ends that act - the hour, a raid, a flood, a new day, a game loaded - takes them away with
## it, and the finished grave stands there the same moment. An open grave cannot be left behind.
##
## THE STEPS (STEPS, in this order; `seen` keeps which were gone through):
##   ground  the people come to their places; then what is to be laid to rest waits beside the place, covered
##   dig     two men open the ground with hoes; the earth is heaped at one end
##   lower   it is brought over the grave and let down
##   earth   those nearest let three handfuls of earth fall in
##   fill    the earth is drawn back in with the hoe and a basket, and a mound rises
##   set     the marker stands: from here on it is the finished grave of Events.graves
##   done    the prayers and offerings of Events.rite go on as they always did
##
## THE WAY OF EACH COMMUNITY, and where it is from. Where the sources disagree or say nothing, nothing is shown.
##   Malay (Muslim): wrapped in white and lowered by hand by men of the family, who bend down at the edge (nobody
##     is shown standing down in the grave); those present let three handfuls of earth fall; the grave is filled; then,
##     as Events.rite already had it, water is poured along it from a kendi, petals are scattered, the two markers
##     stand at head and foot and the talkin is read. Those who dig, lower and cast earth here are men; the women
##     of the family stand a little back with bowed heads. The game has no compass, so which way the grave lies
##     toward the kiblat cannot be shown and is not claimed: it lies as the graves of the kubur do.
##     (en.wikipedia.org/wiki/Islamic_funeral; eresources.nlb.gov.sg/infopedia/articles/SIP_2019-01-16_110931.html;
##     liputan6.com/citizen6/read/3876043; tirto.id/g7Yz)
##   Chinese: the coffin is let down on ropes by the bearers; each of the family lets a handful of earth fall before
##     the grave is filled; the candles and joss sticks are lit only afterwards. Whether the family turns away or
##     kneels while the coffin goes down differs from source to source, so they simply stand with bowed heads.
##     (en.wikipedia.org/wiki/Chinese_funeral_rituals; Journal of the Royal Asiatic Society Hong Kong Branch, 1961;
##     roots.gov.sg/ich-landing/ich/taoism-buddhism-and-community-rituals-in-chinese-funerary-practices)
##   Indian (Hindu): cremation is the custom and is not shown, nor any fire. What is seen comes after it: the ashes,
##     in a pot tied up in yellow cloth, are given to the river or the sea with flowers and little lamps; where the
##     place of remembrance is not by the water they are laid in the earth instead, which is the other way the
##     source names. (pemetaanbudaya.jkkn.gov.my/en/senibudaya/detail/888; en.wikipedia.org/wiki/Antyesti;
##     thestar.com.my, "Final ritual for Karpal at sea", 22 April 2014)
##   Kadazan: in the old days a great jar (tajau), its mouth closed, for those of standing; the rite led by a
##     bobohizan. Only the closed jar is seen being set in the ground. (mysabah.com/wordpress/pogunon-museum;
##     pemetaanbudaya.jkkn.gov.my/en/senibudaya/detail/1155; localcontent.library.uitm.edu.my/16773)
##   Iban: the coffin is carried to the burial ground (pendam) and let down, with the baya, the things the dead is
##     given to take along. The little roof of the finished grave is the game's marker; in life the sungkup is put
##     up much later, at Gawai Antu, so nobody is shown building it.
##     (pemetaanbudaya.jkkn.gov.my/en/senibudaya/detail/1050; theborneopost.com/2024/01/21/tending-to-grief-through-iban-rituals)

const STEPS := ["ground", "dig", "lower", "earth", "fill", "set", "done"]
const EARTH_TIME := AnimsBurial.CAST * 3.0          # three handfuls
const AT := {"ground": 0.0, "dig": 3.0, "lower": 11.0, "earth": 19.0, "fill": 19.0 + EARTH_TIME, "set": 33.0, "done": 36.0}
const WATER_AT := {"ground": 0.0, "lower": 4.0, "set": 12.0, "done": 15.0}   # at the water nothing is dug
const WATER_END := 30.0       # by then the pot has gone under and the flowers have drifted off
const WAIT := 14.0            # seconds after which it begins even if somebody has not arrived
const CASKET := {"melayu": "shroud", "cina": "coffin", "india": "urn", "kadazan": "jar", "iban": "boat"}
const ROPES := ["cina", "iban"]                     # let down on ropes; the others by hand
const PIT := {"india": Vector2(0.62, 0.36), "kadazan": Vector2(1.12, 0.52), "iban": Vector2(1.0, 1.12)}   # the size of the opening (others: 1, 1)
const DEEP := {"india": 0.16, "kadazan": 0.05}        # how deep it is dug (others: ModelsBurial.DEEP); the jar stands in a hollow
const JAR_UP := 0.02                                # ...and as high as in the finished grave
const REST := Vector2(0.3, 0.0)                     # where it waits, in the frame of the grave (x right, z front), times `side`
const HEAP := Vector2(0.0, 0.56)                    # where the earth is heaped, likewise: both on the side the camera is on, and low
const QUIET := ["mourn", "idle", "gong_mourn"]       # what goes on as it is while the others work

var ev: Events
var f: Festival
var act: FestActs.Scene
var comm := ""
var grave: Array = []          # the entry of Events.graves that this is
var water := false             # the ashes are given to the water: no grave is opened
var edge := 0.8                # at the water: how far in front of the place the water begins
var side := Vector2.ONE        # on which side of the grave the camera is (x and z, each 1 or -1): the people stand on the other
var rest := REST               # where what is laid to rest waits, in the frame of the grave (in a burial ground: where there is room, Pusara)
var across := false            # it waits lying across (at the head or the foot of the grave), and is turned as it is carried over
var heap_k := 1.0              # a smaller heap where there is little room
var rest_up := 0.0             # how much higher the ground is where it waits (the edge of a paved path)
var heap := HEAP               # where the earth is heaped, likewise
var lift := 0.0                # how high the ground of the grave lies (a burial ground on a slope)
var bed := 0.0                 # how much higher than the grass it lies (on a bed of stone): the opening is drawn on top of that
var t := 0.0
var step := "ground"
var seen: Array[String] = ["ground"]
var started := false
var marks: Array = []          # [place in the world, role]: "L" and "R" the two who dig and lower, "kin" casts earth, "give" gives the ashes
var root: Node3D
var _n := {}
var _roles := {}               # Part -> role
var _was := {}                 # Part -> [anim, own_time, off] as the rite wants them afterwards
var skin: ShaderMaterial        # what is seen down in the opening (diorama_grave)
var _sunk := false
static var _paint: Shader        # held, so that the graphics driver makes it once and not at every funeral
var _hid: Array[Node3D] = []   # offerings that are set down only afterwards
var _born := 0
var _ran := false
var _beat := 0.0

## Begins with the rite `a` at the grave `e` of Events.graves. `roles`: [x, z, role] in the frame of the rite's venue.
static func begin(events: Events, a: FestActs.Scene, e: Array, by_water: bool, roles: Array, cam_side := Vector2.ONE, water_at := 0.8) -> Burial:
	var b := Burial.new()
	b.ev = events
	b.f = events.f
	b.act = a
	b.comm = str(e[0])
	b.grave = e
	b.water = by_water
	b.side = cam_side
	b.rest = REST * cam_side
	b.heap = HEAP * cam_side
	b.edge = water_at
	b._born = Engine.get_process_frames()
	for r: Array in roles:
		b.marks.append([a.v.at(r[0], r[1]), str(r[2])])
	return b

func _at() -> Dictionary:
	return WATER_AT if water else AT

## Is the finished grave `e` to be kept out of sight for now?
func hides(e: Array) -> bool:
	return is_same(e, grave) and on() and t < float(_at()["set"])

## Is it still going on? Not once its act has ended, by whatever cause (nor if the act was never begun).
func on() -> bool:
	if step == "done" and (not water or t >= WATER_END):
		return false
	if _ran:
		return f.acts.has(act) and not act.over
	return Engine.get_process_frames() - _born < 30

## Have the prayers begun (so that petals, paper and flowers may be scattered)?
func over() -> bool:
	return step == "done"

## Would somebody standing here (in the frame of the grave) stand in the open earth, the heap or what waits beside it?
func in_earth(q: Vector2) -> bool:
	if absf(q.x) < ModelsBurial.PIT_W * 0.5 + 0.07 and absf(q.y) < ModelsBurial.PIT_D * 0.5 + 0.07:
		return true
	if q.distance_to(heap) < 0.24 * heap_k:
		return true
	var long := 0.16 if PIT.has(comm) else 0.33   # (an urn, a jar: small)
	return absf(q.x - rest.x) < (long if across else 0.16) and absf(q.y - rest.y) < (0.16 if across else long)

## Does somebody standing here stand between the camera and the grave?
func in_view(q: Vector2) -> bool:
	return q.dot(side) > 0.25 and absf(q.x * side.y - q.y * side.x) < 0.9

## Every step of the rite's act (Events.rite sets it as part of the act's tick_cb).
func tick(dt: float) -> void:
	if ev.burial != self:   # a game was loaded, or another burial began: this one is no more
		_end()
		return
	if not _ran:
		_ran = true
		_build()
	if not started:
		var all_there := not act.parts.is_empty()
		for p in act.parts:
			all_there = all_there and p.mode != Festival.GO
		started = all_there or act.t > WAIT
	else:
		t += dt
	var at := _at()
	var now := "ground"
	for s: String in STEPS:
		if at.has(s) and t >= float(at[s]):
			now = s
	if now != step:
		step = now
		seen.append(now)
		_turn()
	if step != "done":
		_people()
	_things()
	_sound(dt)

func _build() -> void:
	var g := f.g
	var at := Vector2(grave[1], grave[2])
	root = Node3D.new()
	root.position = Vector3(at.x, g.terrain.walk_y(at.x, at.y) + lift, at.y)
	root.rotation.y = float(grave[3])
	f.add_child(root)
	for q in act.props:   # candles, lamps and offerings wait until the grave is closed
		if is_instance_valid(q) and q.visible:
			q.visible = false
			_hid.append(q)
	act.props.append(root)
	var ids: Array = [CASKET[comm]]
	if water:
		ids.append("garland")
	else:
		ids.append_array(["pit", "rim", "heap", "mound"])
		if comm == "melayu":
			ids.append("mat")
		if comm in ROPES:
			ids.append("ropes")
	for id: String in ids:
		var m := MeshInstance3D.new()
		m.mesh = ModelsBurial.mesh(id)
		if Prefs.low or id in ["pit", "rim", "mat", "ropes", "garland"]:
			m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(m)
		_n["casket" if id == CASKET[comm] else id] = m
	if _n.has("heap"):
		(_n["heap"] as Node3D).position = Vector3(heap.x, 0, heap.y)
		(_n["pit"] as Node3D).position.y = bed + ModelsBurial.LIP
		(_n["rim"] as Node3D).position.y = bed
		skin = ShaderMaterial.new()
		if _paint == null:
			_paint = load("res://shaders/diorama_grave.gdshader")
		skin.shader = _paint
		g.terrain.look.bind(skin)
		_below(_n["pit"])
		(_n["mound"] as Node3D).position.y = bed
	_things()
	ev._show()

## From now on this is drawn as what is down in the opening (or partly).
func _below(m: MeshInstance3D) -> void:
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for k in m.mesh.get_surface_count():
		m.set_surface_override_material(k, skin)

static func _u(x: float, a: float, b: float) -> float:
	return smoothstep(a, b, x)

## Where everything is at the time t.
func _things() -> void:
	if root == null or not is_instance_valid(root):
		return
	var cas: Node3D = _n["casket"]
	if water:
		# the pot stands in the shallows, is let go, drifts out and goes under; the flowers stay on the water
		var wy := Terrain.WATER_Y - root.position.y
		var out := _u(t, float(WATER_AT["lower"]) + 3.0, WATER_END - 4.0)
		var under := _u(t, float(WATER_AT["lower"]) + 5.0, WATER_END - 8.0)
		cas.position = Vector3(sin(t * 0.35) * 0.03 * out, wy - 0.025 - under * 0.17 + sin(t * 1.5) * 0.004, edge + 0.06 + out * 0.75)
		cas.rotation.z = sin(t * 1.1) * 0.05 * (1.0 - under)
		cas.visible = started and t < WATER_END - 7.0
		var gar: Node3D = _n["garland"]
		gar.visible = t >= float(WATER_AT["lower"]) + 2.0 and t < WATER_END
		gar.position = Vector3(0.1 + sin(t * 0.3) * 0.05, wy + 0.004, edge + 0.14 + out * 1.3)
		gar.rotation.y = t * 0.12
		gar.scale = Vector3.ONE * (1.0 - _u(t, WATER_END - 3.0, WATER_END) * 0.9)
		return
	var dig := _u(t, AT["dig"], AT["lower"] - 0.5)
	var fill := _u(t, AT["fill"], AT["set"] - 0.5)
	var is_set := t >= float(AT["set"])
	var open: Vector2 = PIT.get(comm, Vector2.ONE)
	var pit: Node3D = _n["pit"]
	var deep: float = DEEP.get(comm, ModelsBurial.DEEP)
	var up := _u(fill, 0.0, 0.7)   # the floor rises until the ground is level, and then the mound
	pit.visible = dig > 0.0 and up < 1.0 and not is_set
	var k := lerpf(0.3, 1.0, _u(dig, 0.0, 0.5))
	pit.scale = Vector3(open.x * k, maxf(0.02, (deep * dig * (1.0 - up) + ModelsBurial.LIP) / (ModelsBurial.DEEP + ModelsBurial.LIP)), open.y * k)
	skin.set_shader_parameter("grave_in", (root.global_transform * Transform3D(Basis.from_scale(Vector3(open.x * k, 1.0, open.y * k)), Vector3(0, bed, 0))).affine_inverse())
	skin.set_shader_parameter("grave_half", Vector2(ModelsBurial.PIT_W, ModelsBurial.PIT_D) * 0.5)
	skin.set_shader_parameter("grave_deep", deep)
	var rim: Node3D = _n["rim"]
	rim.visible = pit.visible
	rim.scale = Vector3(pit.scale.x, 1.0, pit.scale.z)
	var heap: Node3D = _n["heap"]
	heap.visible = dig > 0.02 and fill < 0.98 and not is_set
	heap.scale = Vector3.ONE * maxf(0.05, dig * (1.0 - fill * 0.9)) * (0.7 if open.y < 0.6 else 1.0) * heap_k
	var mound: Node3D = _n["mound"]
	var full := _u(fill, 0.6, 1.0)
	mound.visible = full > 0.0 and not is_set and comm != "kadazan"
	mound.scale = Vector3(open.x, maxf(0.05, full), open.y)
	# brought over the grave, then let down slowly
	var over := _u(t, AT["lower"], float(AT["lower"]) + 2.4)
	var down := _u(t, float(AT["lower"]) + 2.4, float(AT["earth"]) - 0.4)
	var depth := deep - 0.004 if comm != "kadazan" else lerpf(deep - 0.01, -JAR_UP, up)
	if down > 0.0 and not _sunk:
		_sunk = true
		_below(cas)
	cas.position = Vector3(rest.x * (1.0 - over), sin(over * PI) * 0.035 + (rest_up + (0.018 if _n.has("mat") else 0.0)) * (1.0 - over) - down * depth, rest.y * (1.0 - over))
	cas.rotation.y = PI * 0.5 * (1.0 - over) if across else 0.0
	cas.visible = started and not is_set and (up < 0.6 or comm == "kadazan")   # (it came with them: nothing lies there alone; and then the earth is over it)
	if _n.has("mat"):   # it stays where they took it up, until they have both hands free
		var mat_: Node3D = _n["mat"]
		mat_.position = Vector3(rest.x, rest_up, rest.y)
		mat_.rotation.y = PI * 0.5 if across else 0.0
		mat_.visible = started and t < float(AT["fill"])
	if _n.has("ropes"):
		(_n["ropes"] as Node3D).visible = t >= float(AT["dig"]) + 6.0 and t < float(AT["earth"]) and not is_set

## A step begins: the finished grave appears, the offerings are set down, the people go back to the rite.
func _turn() -> void:
	for p: Festival.Part in _roles:   # each begins the movement of this step at its beginning
		if str(_roles[p]) != "" and act.parts.has(p):
			p.own_time = false
			p.off = -act.t
	if step == "set" or step == "done":
		ev._show()
		for q in _hid:
			if is_instance_valid(q) and not q.has_meta("walled"):
				q.visible = true
		_hid.clear()
	if step == "done":
		for p: Festival.Part in _was:
			if act.parts.has(p):
				var w: Array = _was[p]
				p.anim = w[0]
				p.own_time = w[1]
				p.off = w[2]
		_was.clear()
		_roles.clear()

func _people() -> void:
	for p in act.parts:
		if not _roles.has(p):
			var role := ""
			for mk: Array in marks:
				if (mk[0] as Vector2).distance_to(p.goal) < 0.25:
					role = mk[1]
			_roles[p] = role
			_was[p] = [p.anim, p.own_time, p.off]
			if role != "":
				p.own_time = false
				p.off = -act.t
		p.anim = _anim(str(_roles[p]), str(_was[p][0]), p)

## What one of them does at this step.
func _anim(role: String, was: String, p: Festival.Part) -> String:
	var lower := "grave_lower" if comm in ROPES else "grave_lay"
	match role:
		"L", "R":
			match step:
				"dig": return "grave_dig"
				"lower": return lower
				"earth": return "earth_cast"
				"fill": return "grave_dig" if role == "L" else "grave_tip"
		"kin":
			if step == "earth":
				return "earth_cast"
		"give":
			if step == "lower":
				return "grave_lay"
	if was in QUIET:
		return was
	return "idle" if p.extra != "" and p.extra != "kid" and p.extra != "kin" else "mourn"   # the one who leads the prayers waits

## The hoe in the earth, softly and seldom.
func _sound(dt: float) -> void:
	if step != "dig" and step != "fill":
		_beat = 1.6
		return
	_beat -= dt
	if _beat <= 0.0:
		_beat = 3.0
		f.sound("hoe", root.position, 0.22)

func _end() -> void:
	if root != null and is_instance_valid(root):
		root.visible = false
