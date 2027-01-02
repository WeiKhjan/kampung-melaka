class_name Agents
extends Node3D
## Everyone who moves: villagers at work, hunters, silat warriors, heroes, wild game, tigers, pirates and ships.

class Unit:
	var node: Node3D
	var kind := ""
	var role := ""            # villager, pendekar, hero, beast, tiger, lanun, kancil
	var animal := false
	var pos := Vector2.ZERO
	var trod := Vector2(-9, -9)   # where the ground last felt their step (Look, Trails)
	var path := PackedVector2Array()
	var pi := 0
	var speed := 1.25
	var state := "idle"
	var timer := 0.0
	var anim := "idle"
	var at := 0.0
	var work: Game.Bld
	var home: Game.Bld
	var hp := 30.0
	var hp_max := 30.0
	var atk := 6.0
	var cd := 0.0
	var foe: Unit
	var hero := ""
	var marked := false
	var prey := false         # a tiger or a raider who will fall upon a villager, given the chance (Hayat.PREY)
	var dead := false
	var lift := 0.0
	var target_b: Game.Bld
	var loot := 0.0
	var hunters := 0
	var gun := false          # a soldier with a musket: fights from a few tiles off
	var aimed := false
	var cuts := 0             # a kill: the loads of meat still on it
	var origin := Vector2.ZERO
	var repath := 0.0
	var variant := 0
	var slot := 0             # which work spot at the building is theirs
	var bout := 0
	var perch := 0.0          # height of the work spot (a jetty deck, a shop floor)
	var face := Vector2.ZERO  # which way to look while working
	var cargo := ""           # the kind of goods being carried
	var wt := 0               # on a trip for the household's water: its stage (HomeWater)
	var src: Game.Bld         # the site the load came from
	var dst: Game.Bld          # where the goods in hand (or about to be picked up) are going
	var want := 0.0            # amount to pick up at `src` while walking there (state "pickup")
	var tree := Vector2i(-1, -1)
	var mend_t := 0.0   # wounded warrior without a bed: until the next look for one
	var hurt := 0       # ...the sign of the wound worn meanwhile (AnimsHurt: a sling, a band round the head; 0 = none)
	var gear := 0       # a warrior: 0 in cloth, 1 in hide armour, 2 in a coat from across the sea (Armour)
	var turned := false # ...whose coat has turned the blow it turns in each fight
	var rest   # ...and where the picture of them waits, walks and gets up (Wounded); null = nothing of it
	var tip_t := 0.0    # tavern: seconds left of a stop on the way home (a song, a stumble, a moment at the roadside)
	var tip_act := ""
	var tip_next := 6.0
	var tip_sick := false
	# a fight (see Fight)
	var fighter := false            # has struck or been struck: Fight.tick looks after it
	var swing := -1.0               # seconds into a blow or a throw (-1: none)
	var swing_kind := "attack"
	var swing_foe: Unit
	var swing_dmg := 0.0
	var stop := 0.0                 # hit-stop left
	var reel := 0.0                 # flinching
	var parry := 0.0
	var kvel := Vector2.ZERO        # knocked back at
	var push := Vector2.ZERO        # ...so far (drawn only, like off)
	var lunge := Vector2.ZERO       # the step into a blow (drawn only)
	var shake := Vector2.ZERO
	var hop := 0.0
	var threat: Unit                # whose blow is on its way to them, and the step out of it (drawn only: Fight.dodge)
	var dodge := Vector2.ZERO
	var side := 1.0                 # ...to the left or the right, in turn
	var coil := 0.0                 # a beast gathered for its leap (Fight.spring)
	var berth := Vector2.ZERO       # a fighting distance from a beast (drawn only: Fight.berths), and which side of it
	var berth_a := 0.0
	var eaves: Game.Bld             # on whose verandah they sit out the rain (Dry)
	var bend := Vector2.ZERO        # the body rocked by a blow: which way and how far (radians)
	var bend_v := Vector2.ZERO
	var blow := Vector2.ZERO        # the way the last blow went
	var blow_heavy := false
	var sown := 0       # forester: which sapling of the clearing is being set
	var span := 0.0     # forester: how long this clearing takes
	var mate: Unit            # whoever they stopped to chat with
	var look := 0             # the scene they are going to watch, or watching (Crowd)
	var saw := 0              # and the last one they have watched
	var tool := false
	var comm := "melayu"      # the community they belong to (D.COMM)
	var fem := false          # a woman (decides which of the community's two costumes is worn)
	var garb := ""            # the outfit set they own (Outfits): "" = none, dressed as ever. Apart from who they are (variant)
	var togs := ""            # ...and the set they have on just now: "" in the dress of their people or of their trade
	var garb_t := 0.0         # seconds until it is looked at again whether they are dressed for the hour (_wardrobe); under 0: new, unseen
	var swap := false         # going in by the door of the house only to change, and out again
	var ill := 0.0            # seconds of illness left (0 = well)
	var visit: Game.Bld       # where they are spending the evening, or being nursed
	var place := -1           # which spot there is theirs
	var seat := ""            # how they sit there (Chars.set_seat), "" = on their feet
	var hold := ""            # what is in the right hand at a post or a visit ("" = whatever the animation gives)
	var got := ""             # what they were served there (makanan, tuak, ...)
	var stops := 0            # stalls still to see on a stroll through the bazaar
	var went := {}            # places already visited this evening {building uid: true}
	var went_day := -1
	var owl_day := -1         # the day whose night out they have had (or given up)
	var gone := false         # has left the kampung
	var lying := false        # in a sick-bed (drawn a little smaller so as to fit it)
	var t0 := 0.0             # when the present chat began (for the greeting)
	# --- life stage: the routine being played, and how this person moves ---
	var beat: Life.Beat       # the beat being played (null = none)
	var beats: Array = []     # the routine it belongs to
	var bk := -1              # which beat of it
	var bt := 0.0             # seconds left of it
	var why := "-"            # which routine is loaded: "" work, or the reason nothing can be made
	var walking := false      # crossing the yard to the place of the next beat
	var serial := 0           # this person's own number: gait, looks, order of doing things
	var gait := 1.0           # personal walking speed
	var vel := 0.0            # present walking speed (eases in and out)
	var turning := false      # turning on the spot before setting off
	var pause := 0.0          # lifting or setting down a load
	var bear := "carry"       # how a load is borne: carry (arms), carry_head, carry_pole, carry_log
	var pack := ""            # carry: what the load in hand looks like (Cargo: look/way/size), from the taking up until it is set down
	var pack_own := false     # carry: the load is the walker's own business (an errand in walk mode): Walk gives and takes it
	var worn_p := ""
	var dv := Vector3.ZERO    # carry: drawn only: aside and up to a store's hatch (StoreDoor), added in _place
	var dway := PackedVector3Array()
	var dface := 0.0
	var dstep := false        # the picture walks while the villager stands
	var dv_t := 0.0
	var dw := 0.0             # how much of it, 0..1
	var dturn := 0.0
	var dyaw_on := false      # turned toward the hatch in the picture; dyaw_true is how they really stand
	var dyaw_true := 0.0
	var door_k := -1
	var door_b: Game.Bld
	var sl := 0.0             # height above the ground as drawn (follows `lift` smoothly)
	var off := Vector2.ZERO   # sidestep, drawn only
	var gy := 0.0             # the ground under them, for whom and until when it holds (see _place)
	var gy_pos := Vector2.INF
	var gy_till := -1.0
	var fl := 0.0             # the same for the floor of a building (see _floor)
	var fl_pos := Vector2.INF
	var fl_lift := 0.0
	var fl_till := -1.0
	var near := false         # close to the camera while it is zoomed in: gets sounds, glances and sidesteps
	var seen := true         # somewhere in the picture
	var afloat := false       # boats: in a sampan on a lane between two landings (a beast: swimming there)
	var worn_f := false
	var wet := false           # in the water at play: whatever they carry is laid by (WaterPlay._hands)
	var aboard := false       # in the boat the player steers (Boating): they stand at deck_y, whatever is below
	var deck_y := 0.0
	var sph := -1.0           # phase of the animation when last seen (for its sounds)
	var worn := ""            # what the hands were last dressed for
	var worn_b: Life.Beat
	var worn_w := false
	var worn_h := ""
	var worn_s := ""
	var clocked := false      # keeps the shared clock (people doing one thing together)
	var shrink := 1.0         # how small they are drawn just now (stepping through the little door of a house)
	var door := 0             # coming in or going out by the door of the house: how far along (states "enter", "exit")
	var perch_y := 0.0        # height of the place of the present beat
	var song := false         # making music with others
	var age := 1              # 0 child, 1 grown, 2 old
	var nm := -1              # which name of their community (Life.NAMES)
	var hh := 0               # household: people who share a house (room for families later)
	var pid := 0              # this person's number for good: it goes into the save, and husband and wife know each other by it
	var since := -1           # the day they came to the kampung or were born here (0 = with the founders, -1 = nobody remembers)
	var wed := 0              # whom they are married to (their pid), 0 = nobody
	var kid := 0              # born here: the parent's pid (0 = came from elsewhere)
	var led := false          # the player is walking them about (see Walk)
	var pin := false          # one of the player's favourites (kept in the save)
	var diary: Array = []     # what they have been doing lately: [[hour of the day, Life.doing key], ...], newest last
	var gr := 0.0             # seconds left of a greeting...
	var gm: Unit              # ...and who is being greeted
	var rite := ""            # the custom they are in the middle of with somebody (Customs): what they do instead of the plain greeting
	var chat := ""            # what they do instead of waving while the player's villager talks with them (Meet)
	var hail := 0.0           # not before this time does a passer-by get another greeting
	var glance := 0.0         # when to look at something else
	var rested := -1          # the day of their last rest at noon
	var director: Object = null   # an outside system (a festival) has them: it places and poses them, nobody else touches them (see _held)
	var held := false             # was so at the last step
	var tipsy := 0            # cups of rice wine drunk this evening: merry, rosy, and swaying on the way home; gone by morning  # tavern
	var sip := 0.0            # seconds until the next cup is poured, or tried for
	var cups := 0             # poured for them at this visit
	var worn_t := 0
	var sep := Vector2.ZERO       # how far they are drawn from where they stand, so that no head is in another (ElbowRoom)
	var sep_to := Vector3.ZERO    # where they are on their way to
	var sep_y := 0.0              # and by how much the ground there is higher
	var sep_on := false
	var sep_from := Vector2.ZERO  # where they stood at the last step, and how fast they come along (tiles a second)
	var sep_vel := Vector2.ZERO
	var rose := Vector2.INF       # the bench on a deck they have just got up from
	var ride: Object = null       # boats: waiting for the landing boat or in it, on the way across with their errand (BoatTrips)
	var owe := 0.0            # turns: seconds saved up until they are thought through again (Turns)
	var ago := 0              # ...pictures since
	var turn := 1             # ...how many there are between two turns of theirs
	var post_b: Game.Bld      # ...where they were at their post when last thought through, and what that counted
	var post_n := 0
	var post_e := 0.0
	var from := Vector3.ZERO  # ...the way they are drawn along meanwhile
	var to := Vector3.ZERO

var g: Game
var folk: Array[Unit] = []       # villagers (workers, hunters, idlers)
var guards: Array[Unit] = []     # pendekar
var resting: Array[Unit] = []    # the wounded, as they are seen (Wounded)
var hurt_saved: Array = []       # wounds out of a save, for the next sync (Wounded.restore)
var clergy: Array[Unit] = []     # the ritual leader at each place of worship (not villagers, not workers)
var _eve: Array[Game.Bld] = []   # places to spend the evening (refreshed by sync)
var _shops: Array[Game.Bld] = [] # buildings that are supplied from the stores (refreshed by sync)
var _spot_cache := {}
var _serial := 0
var heroes: Array[Unit] = []
var beasts: Array[Unit] = []     # deer, junglefowl
var foes: Array[Unit] = []       # tiger, pirates
var kancil: Unit
var kith
var crowd
var heed                         # whom those who stand about look at (Heed)
var starred: Unit                # whom the camera is following: others glance at them now and then
var lead := Callable()          # called every step for the villager the player is walking about
var seen := Callable()          # asked which way that villager turns, so that what they do can be seen (Front)
var saved_folk := {}             # community -> [[fem, variant, name, household, job index, house index], ...] from the save
var _houses := 0
var kin: Array[Unit] = []        # children and old people: they live here, but do not work and are not in the count
var shots: Array = []            # projectiles
var ship_node: Node3D
var _crew: DockCrew
var _lighters     # she lies at anchor, and two boats row her goods to the jetty
var _pier: Transform3D
var ship_state := ""
var ship_t := 0.0
var ship_from := Vector3.ZERO
var ship_to := Vector3.ZERO
var raid_boat: Node3D
var raid := {}
var rally_t := 0.0
var _beast_t := 2.0
var _shot_mesh: Mesh

const MAX_FOLK := 96
static var HEADLESS := DisplayServer.get_name() == "headless"
var _zz_t := 3.0
var rig: CamRig          # set by Main: what the camera looks at (null when there is none)
var sfx: Sfx
var clock := 0.0         # one time for everybody: pairs and groups move to it
var _near_r := -1.0      # squared radius around the camera's target in which people are drawn with all the trimmings
var _near_at := Vector2.ZERO
var _crowd: Array[Unit] = []
# Reuse strips one tile wide in crowded views. A person can only meet someone
# within sqrt(0.7) tiles. Insert into the three possible strips in crowd order
# so ties, greetings and avoidance resolve exactly as in the small-crowd loop.
const STRIP_THRESHOLD := 48
var _strips: Array[Array] = []
var _used_strips: Array[int] = []

var _everyone: Array = [folk, clergy, guards, heroes, kin]
var off_hours := false   # true in the evening and at night: nobody is at work
var _cargo := {}

func _init() -> void:
	kith = Kin.new(self)
	crowd = Later.of("crowd").new(self)
	heed = Later.of("heed").new(self)

func _ready() -> void:
	var b := MB.new()
	b.cyl(0.008, 0.008, 0.5, 0, 0, -0.25, Color(0.55, 0.42, 0.28), MB.WOOD, 4, Vector3(PI * 0.5, 0, 0))
	b.cyl(0.0, 0.02, 0.08, 0, 0, 0.25, Color(0.82, 0.84, 0.88), MB.COL, 4, Vector3(PI * 0.5, 0, 0))
	_shot_mesh = b.build()
	if not HEADLESS:
		add_child(Later.of("crowd_shade").new(self))
		add_child(Later.of("soles").new(self))
		add_child(Later.of("wake").new(self))
		add_child(Later.of("eaves").new(self))

func has_foe() -> bool:
	return not foes.is_empty() or not raid.is_empty()

## Where the trouble is: the first attacker, or the beach a boat is making for. Vector3.INF when there is none.
func foe_at() -> Vector3:
	for f in foes:
		if not f.dead and not f.gone:
			return Vector3(f.pos.x, 0, f.pos.y)
	if not raid.is_empty():
		var l: Vector2 = raid["land"]
		return Vector3(l.x, 0, l.y - 1.5)
	return Vector3.INF

# A paused close-up can leave two villagers mid-conversation when the
# village closes. Break the reciprocal references held by the two Units.
func _release_pairs() -> void:
	for group: Array in _everyone:
		for u: Unit in group:
			u.mate = null
			u.gm = null
			u.threat = null

func _exit_tree() -> void:
	_release_pairs()

func clear_all() -> void:
	_release_pairs()
	Wounded.clear(self)
	_crowd.clear()
	_used_strips.clear()
	_strips.clear()
	for l: Array in [folk, guards, heroes, beasts, foes, clergy, kin]:
		for u: Unit in l:
			u.gone = true
			u.node.queue_free()
		l.clear()
	kith.clear()
	starred = null
	_pid = 0
	for b in g.blds:
		b.guests = []
	if kancil:
		kancil.node.queue_free()
		kancil = null
	_clear_crew()
	if ship_node:
		ship_node.queue_free()
		ship_node = null
	if raid_boat:
		raid_boat.queue_free()
		raid_boat = null
	raid = {}
	ship_state = ""

# ---------- creation ----------

var _people := 0

func _unit(kind: String, role: String, p: Vector2, variant := 0, animal := false, age := 1) -> Unit:
	var u := Unit.new()
	u.kind = kind
	u.role = role
	u.animal = animal
	u.variant = variant
	u.pos = p
	u.at = randf() * 10.0
	_people += 1
	u.serial = _people
	u.gait = 0.94 + 0.12 * fposmod(u.serial * 0.618, 1.0)
	u.node = Chars.make_animal(kind) if animal else Chars.make(kind, variant, age)
	if not animal:
		Chars.set_person(u.node, _who(u))
	add_child(u.node)
	_place(u)
	return u

## The number by which a figure is told who it is (Chars.set_person: who of the old walks with a stick): the number
## they keep for good where they have one, else the one of this visit.
func _who(u: Unit) -> int:
	return u.pid if u.pid > 0 else 100000 + u.serial

## Other clothes on the same figure (Chars.redress): what they hold, their mood, their seat and where they stand stay.
func _reskin(u: Unit, kind: String, set_ := "") -> void:
	if u.kind == kind and u.togs == set_:
		return
	u.kind = kind
	u.togs = set_
	Chars.redress(u.node, kind, u.variant, set_, _own_kind(u))

## The same person made again, as old as they now are (Hayat): in the same clothes, with the same mood and seat and
## the same things in hand.
func relook(u: Unit) -> void:
	var rot := u.node.rotation.y
	var vis := u.node.visible
	var was: Anim.Rig = u.node.get_meta(&"rig")
	u.node.queue_free()
	u.tool = false
	u.node = Chars.make(u.kind, u.variant, u.age, u.togs, _own_kind(u) if D.COMM_INFO.has(u.comm) and u.role in ["villager", "kin"] else "")
	Chars.set_person(u.node, _who(u))
	var now: Anim.Rig = u.node.get_meta(&"rig")
	now.mood = was.mood
	now.sit = was.sit
	now.fixed = was.fixed.duplicate()
	now.look_on = was.look_on
	now.look_at = was.look_at
	u.node.scale *= _lying_scale(u)
	u.node.rotation.y = rot
	u.node.visible = vis
	u.worn = ""
	u.sph = -1.0
	add_child(u.node)
	_place(u)

func _place(u: Unit) -> void:
	if clock > u.gy_till or (u.pos != u.gy_pos and (u.near or u.animal or clock > u.gy_till - LOOK_AGAIN + STRIDE)):
		u.gy = ground_y(u.pos)
		u.gy_pos = u.pos
		u.gy_till = clock + LOOK_AGAIN
	var p := Vector3(u.pos.x + u.off.x + u.sep.x, u.gy + u.sl + u.sep_y - (0.17 if u.afloat and u.animal else 0.0), u.pos.y + u.off.y + u.sep.y) + u.dv
	if u.aboard:
		p.y = u.deck_y
	if u.fighter or u.dodge != Vector2.ZERO:
		p += Vector3(u.push.x + u.lunge.x + u.shake.x + u.dodge.x, u.hop, u.push.y + u.lunge.y + u.shake.y + u.dodge.y)
	if u.berth != Vector2.ZERO:
		p += Vector3(u.berth.x, ground_y(u.pos + u.berth) - u.gy, u.berth.y)
	if u.node.position != p:
		u.node.position = p

# Whoever stands still stands on the same ground: it is looked at again only now and then, since it may have been built on.
# So do walkers seen from far away for the length of a short step.
const LOOK_AGAIN := 0.5
const STRIDE := 0.1

## The floor under somebody on the way through a building: they go up its steps and along its deck, not through them.
func _floor(u: Unit) -> float:   # stand
	var stirs := u.pos != u.fl_pos or u.vel > 0.05 or u.sl != u.fl   # (on the move, or on the way up or down a step)
	if clock > u.fl_till or u.lift != u.fl_lift or (stirs and (u.near or clock > u.fl_till - LOOK_AGAIN + STRIDE)):
		u.fl = _floor_now(u)
		u.fl_pos = u.pos
		u.fl_lift = u.lift
		u.fl_till = clock + LOOK_AGAIN
	return u.fl

## The boards of the shadow-play stage under somebody who walks there (0 anywhere else).
func _boards(u: Unit) -> float:
	var b: Game.Bld = g.occ.get(_tile(u.pos))
	return ModelsPlay.wayang_floor(_local(b, u.pos)) if b != null and b.id == "wayang" else 0.0

func _floor_now(u: Unit) -> float:   # stand
	var t := _tile(u.pos)
	var b: Game.Bld = g.occ.get(t)
	if b == null and g.terrain.tile(t.x, t.y) == Terrain.WATER:
		b = pier_at(u.pos)
	if (b == null or b.id == "jalan") and u.vel > 0.05:   # steps that reach out over the edge of the plot
		for d: Vector2 in NEAR8.slice(0, 4):
			var o: Game.Bld = g.occ.get(_tile(u.pos + d))
			if o != null and o != b and o.id != "jalan" and not D.flat(o.id):
				b = o
				break
	if b == null or b.id == "jalan" or b.mesh == null:
		return u.lift
	var gr := Solid.seen(b) if u.led else Solid.of(b)
	var q := _local(b, u.pos)
	if not gr.ready:   # (not read yet: over the water it is the deck all the same)
		return ModelsPlay.DECK if b.id in Solid.DECKS and u.lift == 0.0 and q.y > 0.9 and absf(q.x - 1.0) < 0.72 else u.lift
	if b.id in Solid.DECKS:   # sitting down and getting up: they turn round before the bench, they do not climb it
		if u.visit == b and u.place >= 0 and u.place < _spots(b).size():
			var s: Array = _spots(b)[u.place]
			if s[4] == "stool" and q.distance_squared_to(Vector2(s[0], s[1])) < 0.06:
				return s[2]
		elif u.rose.distance_squared_to(u.pos) < 0.06:
			return ModelsPlay.DECK
	return Solid.level(gr, q, u.sl)

## A point of the map in a building's own frame.
func _local(b: Game.Bld, q: Vector2) -> Vector2:   # stand
	var o := q - Vector2(b.i, b.j) - Vector2(b.w() * 0.5, b.d() * 0.5)
	var cs := cos(b.rot)
	var sn := sin(b.rot)
	var l := Vector2(o.x * cs - o.y * sn, o.x * sn + o.y * cs)
	return b.plan() * 0.5 + (Vector2(-l.x, l.y) if b.flip else l)

## The way between two points in and about a building, round its posts, pots and walls.
func indoors(b: Game.Bld, from: Vector2, to: Vector2, as_seen := false) -> PackedVector2Array:   # stand
	var out := PackedVector2Array()
	if b.mesh != null and b.id != "jalan":
		var gr := Solid.seen(b) if as_seen else Solid.of(b)   # (as_seen: for whoever the player walks, see Solid.seen)
		if gr.ready:
			for q in Solid.way(gr, _local(b, from), _local(b, to)):
				out.append(_world(b, q.x, q.y))
		elif b.id == "wayang" and (_local(b, from).y > ModelsPlay.WAYANG_SCREEN_Z) != (_local(b, to).y > ModelsPlay.WAYANG_SCREEN_Z):
			# its floors are not mapped yet (new, raised, loaded): round by the step at the side, never through the cloth
			var way: Array = [Vector2(2.84, 1.3), Vector2(2.8, 0.6)]
			if _local(b, from).y < ModelsPlay.WAYANG_SCREEN_Z:
				way.reverse()
			for q: Vector2 in way:
				out.append(_world(b, q.x, q.y))
	out.append(to)
	return out

## The height on which people walk. Over the water a pier carries them: its model counts from the shore, not from the bed of the sea.
func ground_y(p: Vector2) -> float:   # stand
	var y := g.terrain.walk_y(p.x, p.y)
	if y < -0.005:
		if y == Terrain.BOAT_Y and pier_at(p) == null:
			return y   # boats: on the water between two landings
		var b: Game.Bld = g.occ.get(_tile(p))   # (a yard laid out over the edge of a stream)
		if (b != null and b.id != "jalan") or pier_at(p) != null:
			return 0.0
	return y

func pier_at(p: Vector2) -> Game.Bld:   # stand
	for b in g.blds:
		if (b.id in Solid.ON_WATER or b.id in Solid.DECKS) and b.cut.has_point(p):
			return b
	return null

## Match the walking population to the game state: jobs, homes, warriors and heroes.
## Every villager is one person with one job (or none) and one bed; they keep both for as long as they can.
func sync() -> void:
	var ist := g.find("istana")
	var spawn := g.door(ist) if ist else Vector2(Terrain.N * 0.5, Terrain.N * 0.44)
	# people: so many villagers of each community (warriors are counted apart)
	var want := {}
	var total := 0
	for c: String in D.COMM:
		want[c] = maxi(0, int(g.comm.get(c, 0)) - int(g.tcomm.get(c, 0)))
		total += int(want[c])
	while total > MAX_FOLK:
		var big: String = D.COMM[0]
		for c: String in D.COMM:
			if int(want[c]) > int(want[big]):
				big = c
		want[big] = int(want[big]) - 1
		total -= 1
	var count := {}
	for u in folk:
		count[u.comm] = int(count.get(u.comm, 0)) + 1
	for c: String in D.COMM:
		while int(count.get(c, 0)) > int(want[c]):
			# whoever leaves is someone without a job, and without a bed, if there is such a person
			var pick := -1
			var best := -1
			for k in folk.size():
				if folk[k].comm != c:
					continue
				var sc := (2 if folk[k].work == null else 0) + (1 if folk[k].home == null else 0) - (2 if folk[k].led else 0) - (8 if g.bonds.is_me(folk[k]) else 0)
				if sc > best or pick < 0:
					best = sc
					pick = k
			var u := folk[pick]
			_drop_load(u)
			_leave_place(u)
			u.gone = true
			folk.remove_at(pick)
			u.node.queue_free()
			count[c] = int(count[c]) - 1
	for c: String in D.COMM:
		while int(count.get(c, 0)) < int(want[c]):
			_serial += 1
			var fem := _serial % 2 == 0
			var look_ := 0
			var was: Array = []
			if saved_folk.has(c) and not (saved_folk[c] as Array).is_empty():   # somebody the save remembers
				was = (saved_folk[c] as Array).pop_front()
				fem = bool(was[0])
				look_ = int(was[1])
			else:
				look_ = _fresh_look(c, fem)
			var u := _unit(D.COMM_INFO[c]["f" if fem else "m"], "villager", spawn + Vector2(randf_range(-1, 1), randf_range(0, 1)), look_)
			u.comm = c
			u.fem = fem
			if was.is_empty():
				u.nm = fresh_name(u)
				u.pid = new_pid()
				u.since = 0 if g.day <= 1 else g.day
			else:
				u.nm = int(was[2])
				if was.size() > 10:   # (saves from before people had lives of their own stop at the favourite, or before it)
					u.pid = int(was[7])
					u.since = int(was[8])
					u.wed = int(was[9])
					u.kid = int(was[10])
				if u.pid <= 0:
					u.pid = new_pid()
				u.hh = int(was[3])
				_houses = maxi(_houses, u.hh)
				var n := g.blds.size()
				u.work = g.blds[int(was[4])] if int(was[4]) >= 0 and int(was[4]) < n else null
				u.home = g.blds[int(was[5])] if int(was[5]) >= 0 and int(was[5]) < n else null
				u.pin = was.size() > 6 and bool(was[6])
				if was.size() > 11 and Outfits.has(str(was[11])):   # (saves from before there were outfit sets stop before it)
					u.garb = str(was[11])
					u.garb_t = -1.0   # (new here: nobody has seen them yet, so they are dressed without ado below)
				if u.work != null:
					u.timer = randf_range(0.0, 1.5)
			folk.append(u)
			count[c] = int(count.get(c, 0)) + 1
	# jobs: workers stay where they are when possible; the nearest idle villager takes each open place — and at a
	# community's signature building, one of that community if any is free
	var need := {}
	for b in g.blds:
		if b.workers > 0:
			need[b] = b.workers
	var idle: Array[Unit] = []
	for u in folk:
		if u.work != null and int(need.get(u.work, 0)) > 0 and D.may_work(u.comm, u.work.id):
			need[u.work] = int(need[u.work]) - 1
		else:
			if u.work != null:
				_quit(u)
			idle.append(u)
	_hosts(need, idle)   # tavern
	for b: Game.Bld in need:
		if not D.halal(b.id):
			continue
		var c := Vector2(b.i + b.w() * 0.5, b.j + b.d() * 0.5)
		var own: String = D.B[b.id].get("comm", "")
		for k in int(need[b]):
			if idle.is_empty():
				break
			var pick := 0
			var best := 1e12
			for q in idle.size():
				var sc := idle[q].pos.distance_squared_to(c) + (1e6 if own != "" and idle[q].comm != own else 0.0) + (1e5 if idle[q].ill > 0.0 else 0.0)
				if g.hayat.trade_fits(idle[q], b.id):   # the trade they chose for themselves
					sc -= 5e4
				if not b.pref.is_empty():   # whose work the player says it is; and of those, somebody who is not keeping a feast
					sc += (1e7 if not b.pref.has(idle[q].comm) else 0.0) + (3e5 if on_feast(idle[q]) else 0.0)
				if sc < best:
					best = sc
					pick = q
			var u: Unit = idle[pick]
			idle.remove_at(pick)
			_hire(u, b)
	# someone of another community keeping a signature building hands over when one of its own is idle
	for u in folk:
		if u.work == null or idle.is_empty():
			continue
		var own: String = D.B[u.work.id].get("comm", "")
		if own == "" or u.comm == own or not u.work.pref.is_empty():
			continue
		for q in idle.size():
			if idle[q].comm == own and D.may_work(idle[q].comm, u.work.id) and (g.run != null or not on_feast(idle[q])):   # (not in the middle of their feast)
				var v: Unit = idle[q]
				var b := u.work
				_quit(u)
				_hire(v, b)
				idle[q] = u
				break
	_dedicate(idle)
	for u in folk:
		if u.garb == "":
			_reskin(u, _kind(u))
		else:
			_change(u, u.garb_t < 0.0)
			u.garb_t = maxf(u.garb_t, 0.0)
	var taken := {}
	for u in folk:
		if u.work != null:
			u.slot = int(taken.get(u.work, 0))
			taken[u.work] = u.slot + 1
	# homes: residents keep their bed; newcomers and the evicted take the free ones; the rest are homeless
	var free := {}
	for b in g.blds:
		if b.res > 0:
			free[b] = b.res
	var roofless: Array[Unit] = []
	for u in folk:
		if u.home != null and int(free.get(u.home, 0)) > 0:
			free[u.home] = int(free[u.home]) - 1
		else:
			if u.home != null:
				u.home = null
				_rouse(u)
			roofless.append(u)
	var houses: Array = free.keys()
	houses.sort_custom(func(a: Game.Bld, b: Game.Bld) -> bool: return D.B[a.id].has("comm") and not D.B[b.id].has("comm"))
	for b: Game.Bld in houses:   # the longhouse first: its beds go to Iban families while there are any without a home
		var own: String = D.B[b.id].get("comm", "")
		for k in int(free[b]):
			if roofless.is_empty():
				break
			var pick := roofless.size() - 1
			if own != "":
				for q in roofless.size():
					if roofless[q].comm == own:
						pick = q
						break
			var u: Unit = roofless[pick]
			roofless.remove_at(pick)
			u.home = b
			_rouse(u)
	for u in folk:   # one house, one household
		if u.home == null:
			continue
		for m in folk:
			if m != u and m.home == u.home and m.hh > 0:
				u.hh = m.hh
				break
		if u.hh <= 0:
			_houses += 1
			u.hh = _houses
	# warriors
	var gel := g.find("gelanggang")
	while guards.size() < g.troops and gel != null:
		var u := _unit("pendekar", "pendekar", g.door(gel), guards.size() % 3)
		u.work = gel
		u.speed = 2.3
		guards.append(u)
	while guards.size() > g.troops:
		var u: Unit = guards.pop_back()
		u.gone = true   # (so that whoever looks at them lets go)
		u.node.queue_free()
	for k in guards.size():
		Chars.set_item(guards[k].node, "r", "" if k < g.armed else "staff")   # a keris once there is one for them
	g.armour.settle(self)   # who wears what
	for u in guards:
		u.work = gel
		u.hp_max = 55.0 * (1.0 + g.hero_bonus("laksamana"))
		# a keris in the hand and the blessing of the Gawai ground make them hit harder
		u.atk = 7.0 * (1.0 + g.hero_bonus("awang")) * (1.0 + g.effect("guard")) * (1.0 + D.KERIS_ATK * g.armed / maxf(1.0, float(g.troops))) * (1.0 + float(D.ARMOUR_ATK[u.gear]))
		u.hp = minf(u.hp_max, maxf(u.hp, u.hp_max * 0.5))
	# heroes
	for h: String in D.HERO_ORDER:
		if g.hero_lvl(h) <= 0:
			continue
		var have: Unit = null
		for u in heroes:
			if u.hero == h:
				have = u
		if have == null:
			have = _unit(D.HEROES[h]["kind"], "hero", spawn + Vector2(randf_range(-1, 1), randf_range(0, 1)))
			have.hero = h
			have.speed = 2.3 if h in ["awang", "laksamana", "jaafar", "jaga"] else 1.2
			heroes.append(have)
		var lv := g.hero_lvl(h)
		have.hp_max = 80.0 + lv * 12.0
		have.hp = have.hp_max
		have.atk = 9.0 + lv * 1.5
		have.work = g.find({"timah": "sawah", "jaafar": "pemburu", "awang": "gelanggang", "meilan": "kedai", "nakhoda": "pelabuhan", "laksamana": "istana", "jaga": "bomba"}[h])
		if have.work == null:
			have.work = ist
	_sync_places()
	Wounded.restore(self)   # (out of a save: who was wounded is wounded still)
	kith.sync()
	saved_folk.clear()
	kith.saved = []

## True while an outside system has this person (u.director): then nothing here moves, poses or dresses them or makes their sounds.
## Taking over puts their load into the stores and frees their seat, and releases them from the player's hand; when the director is
## cleared they go on with their day from where they stand. Asked once a step for everybody, in _tick and in Kin.tick.
func _held(u: Unit) -> bool:
	if u.director == null and not u.held:
		return false
	if is_instance_valid(u.director):
		if not u.held:
			u.held = true
			u.led = false
			var here := u.pos
			take(u)
			if u.role == "clergy":
				u.origin = here
			u.off = Vector2.ZERO
			u.node.visible = true
		return true
	u.director = null
	u.held = false
	u.state = "idle"
	u.timer = randf_range(0.2, 1.5)
	u.path = PackedVector2Array()
	u.pi = 0
	u.vel = 0.0
	u.lift = 0.0
	u.sl = 0.0
	u.at = 0.0
	u.beat = null
	u.speed = D.WALK
	u.seat = ""
	u.hold = ""
	u.worn = "-"        # dress them afresh
	u.node.rotation.x = 0.0
	u.node.rotation.z = 0.0
	return false

## Take a villager out of whatever they are doing (the player walks them about): loads go to the stores, seats are given up.
func take(u: Unit) -> void:
	if u.role == "kin":
		kith._leave_scene(u)
	if g.customs != null:   # (in the middle of a custom with somebody: that is left, both are free)
		g.customs.let_go(u)
	_drop_load(u)
	_leave_place(u)
	if not u.node.visible or u.state == "sleep":
		u.pos = g.door(u.home) if u.home != null else u.pos
		u.node.visible = true
	u.lift = u.sl
	u.beat = null
	u.walking = false
	u.gr = 0.0
	u.vel = 0.0
	u.mate = null
	u.foe = null
	u.path = PackedVector2Array()
	u.pi = 0
	u.state = "led"

## Things going on that a passer-by may join: {at: Vector2, r: how near, ...}. For the festival stage to fill.
var happenings: Array[Dictionary] = []

## Rotate through the least-used looks, even when a village grows in small groups.
## This runs only for new adults. Saved looks and the simulation's RNG stay untouched.
func _fresh_look(comm: String, fem: bool) -> int:
	var counts := PackedInt32Array()
	counts.resize(VillageDress.count(D.COMM_INFO[comm]["f" if fem else "m"]))
	for other in folk:
		if other.comm == comm and other.fem == fem:
			counts[posmod(other.variant, counts.size())] += 1
	var pick := posmod(_serial + D.COMM.find(comm), counts.size())
	for i in counts.size():
		if counts[i] < counts[pick]:
			pick = i
	return pick

## Parent and child, or children of one parent: they do not court or marry each other.
static func family(u: Unit, m: Unit) -> bool:
	return (u.kid > 0 and (u.kid == m.kid or u.kid == m.pid)) or (m.kid > 0 and m.kid == u.pid)

## A name nobody of that community has yet, as long as there are any.
func fresh_name(u: Unit) -> int:
	var used := {}
	for l: Array[Unit] in [folk, kin]:
		for m: Unit in l:
			if m != u and m.comm == u.comm and m.fem == u.fem:
				used[m.nm] = true
	var n := Life.name_count(u.comm, u.fem)
	var at := u.serial * 5
	for k in n:
		if not used.has((at + k) % n):
			return (at + k) % n
	return at % n

## The people as they go into the save (see Game.save_game): who they are, their household, their job and their house,
## whether they are a favourite, and their life so far (number, the day they came, whom they married, whose child they are).
func to_save() -> Array:
	var out: Array = []
	for u in folk:
		out.append([u.comm, u.fem, u.variant, u.nm, u.hh, g.blds.find(u.work), g.blds.find(u.home), u.pin, u.pid, u.since, u.wed, u.kid, u.garb])
	return out

## What is in people's arms while the kampung is being saved (they start again with empty hands): {building: {good: amount}},
## null = the town's stores. What is on its way to a workshop, a house jar or a building's own pile counts as there already, as
## far as there is room; what is on its way to the stores as lying where it came from (as a sledge's load does:
## Moving.stock_for_save); the rest as in the stores.
func hands_for_save() -> Dictionary:
	var out := {}
	for l: Array[Unit] in [folk, kin, heroes]:
		for u in l:
			if u.loot <= 0.0 or u.gone:
				continue
			var r := u.cargo if u.cargo != "" else ("air" if u.wt != 0 else "daging")   # (as _drop_load has it)
			if not D.RES.has(r):
				continue
			var to: Game.Bld = u.home if u.wt != 0 else u.dst
			if to != null and g.blds.has(to) and not D.is_store(to.id):
				var room = g.homewater.room(to) if u.wt != 0 or (r == "air" and g.homewater.is_home(to)) else g.stock_cap(to, r)
				var got := clampf(room - g.stock_of(to, r) - float((out.get(to, {}) as Dictionary).get(r, 0.0)), 0.0, u.loot)
				_lay(out, to, r, got)
				_lay(out, u.src if to != u.src else null, r, u.loot - got)
			else:
				_lay(out, u.src, r, u.loot)
	return out

func _lay(out: Dictionary, b: Game.Bld, r: String, n: float) -> void:
	if n <= 0.0:
		return
	if b != null and (not g.blds.has(b) or D.is_store(b.id)):
		b = null
	if not out.has(b):
		out[b] = {}
	out[b][r] = float(out[b].get(r, 0.0)) + n

var _pid := 0

## A number nobody has had before.
func new_pid() -> int:
	_pid += 1
	return _pid

## The villager with that number (null once they have gone).
func by_pid(pid: int) -> Unit:
	if pid <= 0:
		return null
	for l: Array[Unit] in [folk, kin]:
		for u: Unit in l:
			if u.pid == pid and not u.gone:
				return u
	return null

## A name of that community that nobody carries yet, for somebody who is not here yet (a newborn).
func free_name(comm: String, fem: bool) -> int:
	var used := {}
	for l: Array[Unit] in [folk, kin]:
		for m: Unit in l:
			if m.comm == comm and m.fem == fem:
				used[m.nm] = true
	if g.fest != null and g.fest.events != null:   # nor the name of a child still in the cradle
		for e: Array in g.fest.events.births:
			if e.size() >= 5 and e[1] == comm and bool(e[2]) == fem:
				used[int(e[3])] = true
	var n := Life.name_count(comm, fem)
	var at := randi() % n
	for k in n:
		if not used.has((at + k) % n):
			return (at + k) % n
	return at

## People from a save, to be brought back by the next sync. Older saves have none: everyone is then drawn afresh.
func remember(d: Dictionary) -> void:
	saved_folk = {}
	kith.saved = []
	_pid = 0
	var l = d.get("folk", [])
	if typeof(l) == TYPE_ARRAY:
		for e in l:
			if typeof(e) == TYPE_ARRAY and e.size() >= 7 and D.COMM.has(e[0]):
				if not saved_folk.has(e[0]):
					saved_folk[e[0]] = []
				(saved_folk[e[0]] as Array).append((e as Array).slice(1))
				if e.size() > 8:
					_pid = maxi(_pid, int(e[8]))
	l = d.get("kin", [])
	if typeof(l) == TYPE_ARRAY:
		for e in l:
			if typeof(e) == TYPE_ARRAY and e.size() >= 7 and D.COMM.has(e[0]):
				kith.saved.append(e)
				if e.size() > 7:
					_pid = maxi(_pid, int(e[7]))

func name_of(u: Unit) -> String:
	if u.hero != "":
		return L.t("h_" + u.hero)
	return Life.name_of(u.comm, u.fem, u.nm if u.nm >= 0 else u.serial)

## A number between 0 and 1 that is always the same for one person (and different for another).
func frac(u: Unit, salt := 0) -> float:
	return fposmod((u.serial + salt * 7) * 0.61803, 1.0)

func yaw(d: Vector2) -> float:
	return atan2(d.x, d.y)

## An open piece of ground within r of a point, where nothing stands between it and the camera. INF when there is none.
func open_near(p: Vector2, r: float) -> Vector2:
	for k in 14:
		var q := p + Vector2(randf_range(-r, r), randf_range(-r, r)) if k > 0 else p + Vector2(0.3, 0.35)
		var t := _tile(q)
		if g.grid.is_point_solid(t) or g.occ.has(t) or g.terrain.tile(t.x, t.y) == Terrain.JUNGLE:
			continue
		var s := t + Vector2i(1, 1)
		if g.is_solid(s) or g.terrain.tile(s.x, s.y) == Terrain.JUNGLE:
			continue
		var at := g.terrain.clear_of(Vector2(t.x + 0.5, t.y + 0.5).lerp(q, 0.4), 0.3)   # stand
		if _tile(at) != t and (g.occ.has(_tile(at)) or not g.terrain.bars(at, 0.2).is_empty()) or g.terrain.by_laid(at, 0.6):
			continue
		return at
	return Vector2.INF

# ---------- movement ----------

func _tile(p: Vector2) -> Vector2i:
	return Vector2i(clampi(int(floor(p.x)), 0, Terrain.N - 1), clampi(int(floor(p.y)), 0, Terrain.N - 1))

## Beside the houses' steps and jars, the trees and the stones.
func clear_spot(p: Vector2, wide := 5, far := 26) -> Vector2:   # stand
	if _room_at(p, wide):
		return p
	for r in range(1, far):
		for k in 6 + r * 2:
			var q := p + Vector2.from_angle((k + 0.25 * (r % 2)) * TAU / (6 + r * 2)) * r * 0.1
			if _room_at(q, wide):
				return q
	return p

## Room for a person at this point of open ground: no trunk, stone, post, step or eave of any building round about.
func _room_at(p: Vector2, wide := 5) -> bool:   # stand
	var t := _tile(p)
	if g.grid.is_point_solid(t) or not g.terrain.clear_at(p, 0.15) or (Terrain.by_water(p.x, p.y, 0.12) and not g.terrain.bridge.has(t) and not g.terrain.ferry.has(t)):
		return false
	return _room_beside(p, t, wide)

## The same as far as the buildings go.
func _room_beside(p: Vector2, t: Vector2i, wide := 5) -> bool:
	var on: Game.Bld = g.occ.get(t)
	if on != null and on.id != "jalan" and on.id != "sawah" and not D.flat(on.id):
		return on.id in Solid.ON_WATER
	# the tiles that lie within 0.4 to all sides: this one, and one more along each side it is near to
	var a := _tile(p - Vector2(0.4, 0.4))
	var z := _tile(p + Vector2(0.4, 0.4))
	var last: Game.Bld = null
	for j in range(a.y, z.y + 1):
		for i in range(a.x, z.x + 1):
			var b: Game.Bld = g.occ.get(Vector2i(i, j))
			if b == null or b == last or b.id == "jalan" or D.flat(b.id) or b.mesh == null:
				continue
			last = b
			var gr := Solid.of(b)
			if gr.ready:
				var l := _local(b, p)
				if not Solid.roomy(gr, Vector2i(floori(l.x / Solid.CELL), floori(l.y / Solid.CELL)), 0.0, wide):
					return false
	return true

const NEAR8 := [Vector2(0.4, 0), Vector2(-0.4, 0), Vector2(0, 0.4), Vector2(0, -0.4), Vector2(0.4, 0.4), Vector2(-0.4, -0.4), Vector2(0.4, -0.4), Vector2(-0.4, 0.4)]

## Near p, but not where somebody else stands or is on the way to stand; `also`: more places that are taken.
func apart(u: Unit, p: Vector2, also := PackedVector2Array()) -> Vector2:   # stand
	var full := also.duplicate()
	for l: Array[Unit] in [folk, kin, clergy, heroes, guards]:
		for v in l:
			if v != u and v.node.visible:
				var q := v.pos if v.pi >= v.path.size() else v.path[v.path.size() - 1]
				if absf(q.x - p.x) < 1.6 and absf(q.y - p.y) < 1.6:
					full.append(q)
	var best := p
	var most := -1.0
	for k in 25:
		var q := clear_spot(p + (Vector2.ZERO if k == 0 else Vector2.from_angle(k * TAU / 8.0 + float((k - 1) / 8) * 0.4) * 0.3 * (1.0 + float((k - 1) / 8))))
		var d := 9.0
		for o in full:
			d = minf(d, o.distance_to(q))
		if d > most:
			most = d
			best = q
		if d >= 0.27:
			break
	return best

func go(u: Unit, dest: Vector2, exact := false) -> void:
	var out := Pusara.leave(g, u.pos, dest) if not u.animal else PackedVector2Array()
	if not out.is_empty():   # from among the graves: out by the gate first, and on from there
		var here := u.pos
		u.pos = out[out.size() - 1]
		go(u, dest, exact)
		u.pos = here
		out.append_array(u.path)
		u.path = out
		return
	if not u.animal and not exact:
		dest = clear_spot(dest)
	var a := _tile(u.pos)
	var b := _tile(dest)
	u.path = PackedVector2Array()
	u.pi = 0
	var shut := g.grid.is_point_solid(b)
	if a != b and (not shut or (Gorge.on and Gorge.between(u.pos, dest))):
		var was := g.grid.is_point_solid(a)
		if was:
			g.grid.set_point_solid(a, false)
		var pts := g.grid.get_point_path(a, b) if not shut else PackedVector2Array()
		if pts.is_empty() and Gorge.on:   # no way right up to it: to the ground beside it, not straight on through the air
			pts = Gorge.way(g.terrain, g.grid, a, b)
		if was:
			g.grid.set_point_solid(a, true)
		# keep to one side of the way, so that people coming the other way pass by
		for k in range(1, pts.size() - 1):
			var d := (pts[k + 1] - pts[k - 1]).normalized()
			u.path.append(pts[k] + Vector2(-d.y, d.x) * ((0.15 if not u.animal else 0.0) + (0.0 if u.tipsy <= 0 else (0.15 if k % 2 == 0 else -0.24))) +   # (the tipsy weave a little)
				Vector2(_sway(), _sway()))
	for k in (0 if u.animal else u.path.size()):   # stand: past the steps and eaves of the houses along the lane
		if not _room_at(u.path[k]):   # (where there is room for the whole body there is room for the feet)
			u.path[k] = clear_spot(clear_spot(u.path[k], 5, 4), 2, 7)
	u.path.append(dest)
	if u.animal:
		return
	# stand: out of the house by its own floor, then round the trunks, stones and bushes on the way
	var b0: Game.Bld = g.occ.get(a)
	if b0 == null:
		b0 = pier_at(u.pos)
	if b0 != null and b0.id != "jalan" and b0.id != "sawah" and not D.flat(b0.id):
		var cut := b0.cut.grow(0.12)
		var last := 0
		while last < u.path.size() - 1 and cut.has_point(u.path[last]):
			last += 1
		var on := u.path.slice(last)
		if u.path.size() == 1 and not cut.has_point(dest):   # shut in between walls and plots: by the door
			on = PackedVector2Array([g.door(b0), dest])
		var way := indoors(b0, u.pos, on[0])
		way.append_array(_fields(on[0], g.terrain.bend(on[0], on.slice(1))))
		u.path = way
		return
	u.path = _straighter(u.pos, g.terrain.bend(u.pos, u.path))
	u.path = _fields(u.pos, u.path)

## How far off the line somebody walks. (Whoever walks only for show has a die of their own: the kampung's luck is not touched, DayLife.)
var show_dice: RandomNumberGenerator = null
func _sway() -> float:
	return randf_range(-0.06, 0.06) if show_dice == null else show_dice.randf_range(-0.06, 0.06)

## The same way without its loops: going round one bush after another can lead back and forth, and the lane runs by the middle of
## every tile. Cut across wherever a body fits through.
func _straighter(from: Vector2, path: PackedVector2Array) -> PackedVector2Array:   # stand
	var out := PackedVector2Array()
	var at := from
	var k := 0
	while k < path.size():
		var to := k
		var ln := at.distance_to(path[k])
		var most := mini(k + 12, path.size()) - 1
		for q in range(k + 1, most + 1):
			ln += path[q].distance_to(path[q - 1])
		for q in range(most, k, -1):   # the farthest that can be reached: from the far end, and the first that will do
			var d := at.distance_to(path[q])
			# winding: anywhere one gets through; a corner at either end: over open ground only
			if d < 3.6 and ((ln > d * 1.2 and _open_way(at, path[q], 0.08)) or (d < 2.6 and (k == 0 or q == path.size() - 1) and _open_way(at, path[q], 0.15))):
				to = q
				break
			ln -= path[q].distance_to(path[q - 1])
		out.append(path[to])
		at = path[to]
		k = to + 1
	return out

func _open_way(a: Vector2, b: Vector2, body: float) -> bool:   # stand
	var ln := a.distance_to(b)
	for k in range(1, ceili(ln / 0.15)):
		var p := a.lerp(b, k * 0.15 / ln)
		var t := _tile(p)
		if g.grid.is_point_solid(t) or g.terrain.bridge.has(t) or Terrain.by_water(p.x, p.y, 0.12) or not g.terrain.clear_at(p, body):
			return false
		if body > 0.1 and not (_room_beside(p, t) if body == 0.15 else _room_at(p)):   # (all but the buildings has just been looked at)
			return false
	return true

## Across the fields, but not through the huts and scarecrows that stand in them.
func _fields(from: Vector2, path: PackedVector2Array) -> PackedVector2Array:   # stand
	var out := PackedVector2Array()
	var p := from
	var k := 0
	while k < path.size():
		var b: Game.Bld = g.occ.get(_tile(path[k]))
		if b == null or b.id != "sawah":
			b = g.occ.get(_tile(p))
		if b == null or b.id != "sawah":
			out.append(path[k])
		else:
			while k < path.size() - 1 and g.occ.get(_tile(path[k])) == b:   # in at one side, out at the other
				k += 1
			out.append_array(indoors(b, p, path[k]))
		p = path[k]
		k += 1
	return out

## Advance along the path; true once the destination is reached. People turn before they set off, get going within
## a step or two and slow down before they stop; the cruising speed makes up for the time that takes.
func step(u: Unit, dt: float) -> bool:
	if dt <= 0.0:
		return false   # (the game stands still: nobody arrives, and nothing is handed over)
	if Gorge.on and u.pi < u.path.size():
		Gorge.keep(g, u)
	if u.pi >= u.path.size():
		u.vel = 0.0
		return true
	var tgt := u.path[u.pi]
	var d := tgt - u.pos
	var dist := d.length()
	if u.animal or u.role == "lanun":
		var mv := u.speed * dt
		if dist <= mv:
			u.pos = tgt
			u.pi += 1
		else:
			u.pos += d / dist * mv
			_face(u, d, dt)
		return u.pi >= u.path.size()
	var sp := u.speed * u.gait * EASE * g.speed_at(u.pos) * g.walk_mul   # people walk faster on a path
	if u.age == 2 and g.run == null and (u.node.get_meta(&"rig") as Anim.Rig).stick != "":
		sp *= STICK_PACE   # the old with a walking stick take their time (not in a Cabaran run, which goes as it always went)
	if u.tipsy > 0:
		sp *= TIPSY_PACE   # tavern
		if _tipsy_way(u, dt):
			u.vel = 0.0
			return false
	if u.vel < 0.1 and dist > 0.05:
		var left := absf(angle_difference(u.node.rotation.y, atan2(d.x, d.y)))
		if left > 1.1:
			_face(u, d, dt)
			return false
	var goal := sp
	if u.pi == u.path.size() - 1 and dist < 0.22:
		goal = sp * maxf(0.4, dist / 0.22)
	u.vel = move_toward(u.vel, goal, sp * dt * (3.6 if goal >= u.vel else 6.0))
	var mv := u.vel * dt
	if dist <= maxf(mv, 0.004):
		u.pos = tgt
		u.pi += 1
		if u.pi >= u.path.size():
			u.vel = 0.0
		elif _catching and mv > dist + 0.004:   # turns: a long step does not end at every bend
			return step(u, dt * (1.0 - dist / mv))
	else:
		u.pos += d / dist * mv
		_face(u, d, dt)
	return u.pi >= u.path.size()

## How somebody walks just now, beyond putting one foot before the other: brisk to work in the morning with a
## yawn here and there, wiping the brow at midday, tired or humming in the evening, a look round now and then.
## It changes every few seconds, and not for everybody at once.
func _gait(u: Unit) -> String:
	var slot := int(clock / 6.0 + u.serial * 0.37)
	var h := fposmod(sin(float(slot * 131 + u.serial * 977)) * 43758.5453, 1.0)
	var t: float = g.sky.t
	if u.ill > 0.0:
		return "walk_tired"
	if t >= D.WAKE_AT or t < 0.07:
		if h < 0.2:
			return "walk_yawn"
		if h < 0.5:
			return "walk_brisk"
	elif t > 0.2 and t < 0.34:
		if h < 0.16:
			return "walk_wipe"
	elif t >= D.WORK_END:
		if h < 0.34:
			return "walk_tired"
		if h < 0.52:
			return "walk_hum"
	if h > 0.9:
		return "walk_look"
	if h > 0.84:
		return "walk_hum"
	return "walk"

## tavern: the way home is not walked in one go. true = standing just now (see _tipsy_stop).
func _tipsy_way(u: Unit, dt: float) -> bool:
	if u.director == g.fest and g.run == null:
		return false   # (called to a feast or a funeral: nobody plays the stop out there, they would stand for good)
	if u.tip_t > 0.0:
		return true
	if u.role != "villager" or u.visit != null or u.pi >= u.path.size() - 1 or u.vel < 0.2:
		return false
	u.tip_next -= dt
	if u.tip_next > 0.0:
		return false
	u.tip_next = randf_range(10.0, 20.0)
	var h := randf()
	if u.tipsy >= D.CUPS_MAX and not u.tip_sick and h < 0.16:
		u.tip_sick = true   # (once is enough)
		u.tip_act = "tipsy_retch"
		u.tip_t = 5.6
		u.node.rotation.y += PI * 0.5 * (1.0 if randf() < 0.5 else -1.0)   # aside, off the road
	elif h < 0.58:
		u.tip_act = "tipsy_sing"
		u.tip_t = 4.0
	else:
		u.tip_act = "tipsy_stumble"
		u.tip_t = 1.9
	g.stats["tipsy_" + u.tip_act.trim_prefix("tipsy_")] = int(g.stats.get("tipsy_" + u.tip_act.trim_prefix("tipsy_"), 0)) + 1
	return true

func _tipsy_stop(u: Unit, dt: float) -> void:
	var was := u.tip_t
	u.tip_t = maxf(0.0, u.tip_t - dt)
	if u.tip_act == "tipsy_retch":
		for at: float in AnimsVariety.RETCH_AT:
			if 5.6 - was < at and 5.6 - u.tip_t >= at:
				var th := u.node.rotation.y
				Fx.sick(self, Vector3(u.pos.x + sin(th) * 0.13, u.gy + u.sl + 0.2, u.pos.y + cos(th) * 0.13), Vector3(sin(th), -0.6, cos(th)))
				if u.near:
					g.sound.emit("cough", Vector3(u.pos.x, 0.3, u.pos.y))

const EASE := 1.05
const STICK_PACE := 0.86   # how fast somebody old goes who walks with a stick, times a walk
const TIPSY_PACE := 0.68   # tavern: how fast one gets home after a cup or two

## Turn toward a direction: quick at first, settling softly, never faster than a person spins on their heel.
func _face(u: Unit, d: Vector2, dt: float) -> void:
	if d.length_squared() < 0.0001:
		return
	if u.led and seen.is_valid():
		d = seen.call(u, d)
	var left := angle_difference(u.node.rotation.y, atan2(d.x, d.y))
	if u.animal:
		u.node.rotation.y += left * (1.0 - exp(-dt * 10.0))
	else:
		u.node.rotation.y += clampf(left * (1.0 - exp(-dt * 9.0)), -8.0 * dt, 8.0 * dt)

func _rand_in(b: Game.Bld, m := 0.5) -> Vector2:
	var pl := b.plan()
	var gr := Solid.of(b) if b.mesh != null else null
	var best := g.door(b)
	var most := -1.0
	for k in 40:   # stand: somewhere with room for a person, away from the others there
		var p := Vector2(randf_range(m, pl.x - m), randf_range(m, pl.y - m))
		if gr != null and gr.ready and not Solid.roomy(gr, Vector2i(floori(p.x / Solid.CELL), floori(p.y / Solid.CELL)), -1.0):
			continue
		var q := _world(b, p.x, p.y)
		var d := 0.6
		for v: Unit in guards + folk + heroes:
			d = minf(d, q.distance_to(v.pos if v.pi >= v.path.size() else v.path[v.path.size() - 1]))
		if d > most:
			most = d
			best = q
	return best

func _jungle_near(p: Vector2, r: int) -> Vector2:
	for k in 30:
		var t := _tile(p) + Vector2i(randi_range(-r, r), randi_range(-r, r))
		if g.terrain.tile(t.x, t.y) == Terrain.JUNGLE and not g.occ.has(t) and not g.is_cleared(t.x, t.y):
			return g.terrain.clear_of(Vector2(t.x + 0.5, t.y + 0.5))   # stand
	return p

# ---------- per-frame ----------

## One step of everyone who moves; called by Game right after its own step, so both always see the same time.
func tick(dt: float) -> void:
	var t0 := Time.get_ticks_usec()
	_tick(dt)
	t0 = Time.get_ticks_usec() - t0
	prof += t0
	prof_max = maxi(prof_max, t0)

static var prof := 0        # microseconds spent on people (see Review.bench)
static var prof_max := 0

func _tick(dt: float) -> void:
	var night := g.sky.is_night()        # for heroes, guards and beasts
	var ph := g.phase()                  # the villagers' own day: work, evening, sleep
	var asleep := ph == "sleep"
	off_hours = ph != "work"
	rally_t -= dt
	for b in g.blds:
		b.manned = b.active   # (a villager who looks for an open place before its keeper has been counted reads this)
		b.active = 0   # counted afresh below: who is at their post this frame
		b.eff = 0.0
	_zz(dt, asleep)
	clock += dt
	if not _porters.is_empty():
		StoreDoor.before(self, dt)   # carry
	if not resting.is_empty() or not Wounded._cloths.is_empty():
		Wounded.before(self)
	Solid.work(1.2 if Turns.now() < 3 else 0.7)   # stand: the floors and posts of the houses, a little at a time
	_survey(dt)
	_rice(dt)
	var share := Turns.now() if g.run == null else 1
	var sharing := share > 1
	if sharing:
		_eye()
	elif _share > 1:   # everybody has every picture again: what was saved up is let go
		for l: Array[Unit] in [folk, kin]:
			for u in l:
				u.owe = 0.0
	var all_now := _share <= 1   # (the first time round everybody has a turn: what they count for at their posts is noted)
	_share = share
	var ill := 0
	for u in folk:
		if u.ill > 0.0:
			ill += 1
		if _held(u):
			u.owe = 0.0
			continue
		if u.ride != null and g.boats.carries(u):   # boats: on the way across in the landing boat
			u.owe = 0.0
			continue
		if u.ill > 0.0:
			pass
		elif asleep and u.state == "sleep" and u.home != null and not u.led and not _early(u):
			continue   # indoors and asleep
		if u.led:
			u.owe = 0.0
			lead.call(u, dt)
			_animate(u, dt)
			continue
		if sharing:
			if all_now or not _later(u, dt):
				_turn(u, dt, asleep)
			continue
		_think(u, dt, asleep)
	g.sick = ill
	crowd.tick(dt)
	kith.tick(dt)
	_doors(dt)
	for u in kin:
		if _held(u):
			continue
		if u.garb != "" and u.togs != u.garb:   # (given a set under the player's eyes: on when nobody looks, or indoors)
			_change(u)
		if u.led:
			lead.call(u, dt)
		if u.node.visible:
			if sharing and not u.led and _turns_of(u) == share and u.owe + dt <= Turns.OWED and (Engine.get_process_frames() - u.serial) % share != 0:
				u.owe += dt   # turns: out of the picture nobody has to be drawn where they stand
				continue
			_animate(u, dt + u.owe)
			u.owe = 0.0
	for u in clergy:
		if _held(u):
			continue
		u.node.visible = not asleep
		if not asleep:
			_keeper(u, dt)
			_animate(u, dt)
	Fight.berths(self, dt)
	for u in heroes:
		if _held(u):
			continue
		_hero(u, dt, night)
		if u.rest != null or u.state == "recover":
			Wounded.after(self, u, dt)   # the wounded, seen
		_animate(u, dt)
	for u in guards:
		if _held(u):
			continue
		_guard(u, dt)
		Later.of("armour_scene").hold(self, u)   # what they wear, and where the shield is
		if u.rest != null or u.state == "recover":
			Wounded.after(self, u, dt)   # the wounded, seen: waiting at the arena, on the way to a bed, well again
		_animate(u, dt)
	_beasts(dt)
	_foes(dt)
	Fight.clear(self)
	_towers(dt)
	_shots(dt)
	_ship(dt)
	if kancil:
		_kancil(dt)
	if not HEADLESS:
		ElbowRoom.tick(self, dt)
		heed.tick(dt)

func _think(u: Unit, dt: float, asleep: bool) -> void:
	if u.garb != "":
		u.garb_t -= dt
		if u.garb_t <= 0.0:
			u.garb_t = WARDROBE_EVERY
			_wardrobe(u)
	_villager(u, dt, asleep)
	if u.pack != "" or u.dw > 0.0 or u.state == "pickup":
		StoreDoor.after(self, u, dt)   # carry: the hatch of the store
	_animate(u, dt)

# ---------- taking turns (Turns) ----------

var _share := 1                  # pictures between two turns of those out of sight, as at the last step
var _catching := false           # whoever is thought through just now has time saved up (step)
var _eye_at := Vector3.ZERO      # what the camera sees, as in Anim._survey
var _eye_x := Vector3.RIGHT
var _eye_y := Vector3.UP
var _eye_w := -1.0
var _eye_h := -1.0
var _eye_px := 0.0               # how tall a person is in the picture, in pixels
var _inside := false             # the one last asked about (_turns_of) is in the picture

func _eye() -> void:
	_eye_w = -1.0
	if rig == null or rig.cam == null or not rig.cam.is_inside_tree():
		return
	var cam := rig.cam
	var sz := rig.vp_size()
	var xf := cam.global_transform
	_eye_at = xf.origin
	_eye_x = xf.basis.x
	_eye_y = xf.basis.y
	_eye_h = cam.size * 0.5 + 1.2   # (a margin: for shadows, tall loads, and the way the view moves until the next turn)
	_eye_w = cam.size * 0.5 * sz.x / maxf(1.0, sz.y) + 1.2
	_eye_px = 0.55 * float(cam.get_window().size.y) / cam.size
	if Eyes.on:   # (how tall whoever stands a tile away is; the farther the less: _turns_of)
		_eye_px *= cam.size * 0.5

## How many pictures lie between two turns of this one: 1 for whoever is seen well, and for whoever does something
## together with somebody else step by step.
func _turns_of(u: Unit) -> int:
	if u.swing >= 0.0 or u.gr > 0.0 or u.dw > 0.0 or u.tip_t > 0.0 or u == starred or u.rite != "" or u.chat != "" or u.state == "pair" or (u.state == "haul" and u.bear == "carry_pair") or Anim.photo.w > 0.0:
		return 1
	_inside = false
	if not u.node.visible or _eye_w < 0.0:
		return _share
	var d := u.node.position - _eye_at
	var px := _eye_px
	if Eyes.on:
		if not Eyes.sees(u.node.position, 1.0):
			return _share
		px *= Eyes.size(u.node.position)
	elif absf(d.dot(_eye_x)) > _eye_w or absf(d.dot(_eye_y)) > _eye_h:
		return _share
	_inside = true
	if px > 36.0:   # (of middling size only when all else was not enough: they glide on and move their limbs in between all the same)
		return 1 if _share < 3 or px > Anim.TALL else 2
	return mini(_share, 2 if px > 20.0 else 3)

## Not their turn yet: the time is saved up for them, and they count where they counted. Those in the picture are drawn
## on along the way they went last time.
func _later(u: Unit, dt: float) -> bool:
	var n := _turns_of(u)
	u.turn = n
	if n <= 1 or u.owe + dt > Turns.OWED or (Engine.get_process_frames() - u.serial) % n == 0:   # (Agents._idler looks at the pictures in the same way)
		return false
	u.owe += dt
	u.at += dt
	u.ago += 1
	if u.post_b != null and u.post_b == u.work:
		u.post_b.active += u.post_n
		u.post_b.eff += u.post_e
	if not _inside:
		return true
	if u.from != u.to:
		u.node.position = u.from.lerp(u.to, minf(1.0, (u.ago + 1.0) / n))
		if u.ago + 1 >= n:
			u.from = u.to
	if not HEADLESS and u.seen:
		Chars.pose(u.node, u.anim if u.pack == "" and not u.dstep else StoreDoor.anim(u), clock if u.clocked else u.at)
	return true

func _turn(u: Unit, dt: float, asleep: bool) -> void:
	var b := u.work
	var n := b.active if b != null else 0
	var e := b.eff if b != null else 0.0
	var state := u.state
	var was := u.node.position
	_catching = u.owe > 0.0
	u.at -= u.owe
	var h := dt + u.owe
	u.owe = 0.0
	u.ago = 0
	_think(u, h, asleep)
	_catching = false
	u.post_b = null
	if b != null and b.active > n and u.state == state:
		u.post_b = b
		u.post_n = b.active - n
		u.post_e = b.eff - e
	u.from = Vector3.ZERO
	u.to = Vector3.ZERO
	if u.turn > 1 and _inside and u.node.visible:
		var p := u.node.position
		if p != was and p.distance_squared_to(was) < 0.25:
			u.from = was
			u.to = p
			u.node.position = was.lerp(p, 1.0 / u.turn)

## A single draw for the dancers' steps in the close-up (the crowd has Soles).
static func foot_shadows(count: int) -> MultiMeshInstance3D:
	var mat := ShaderMaterial.new()
	mat.shader = Game._contact_shader()
	mat.set_shader_parameter("half_size", Vector2(0.25, 0.25))
	mat.render_priority = -1
	var patch := PlaneMesh.new()
	patch.size = Vector2(0.6, 0.5)
	patch.material = mat
	var batch := MultiMesh.new()
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.mesh = patch
	batch.instance_count = count
	var shade := MultiMeshInstance3D.new()
	shade.multimesh = batch
	shade.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return shade

func _index_crowd() -> void:
	for i in _used_strips:
		_strips[i].clear()
	_used_strips.clear()
	if _crowd.size() < STRIP_THRESHOLD:
		return
	if _strips.is_empty():
		for i in Terrain.N + 3:
			_strips.append([])
	for u in _crowd:
		var x := clampi(floori(u.pos.x), 0, Terrain.N)
		for i in range(x, x + 3):
			if _strips[i].is_empty():
				_used_strips.append(i)
			_strips[i].append(u)

## Who is close enough to the camera to deserve the finer things: sounds, glances, stepping aside.
func _survey(dt: float) -> void:
	_near_r = -1.0
	var view := 1e9          # squared radius of the ground in the picture, with a margin
	var mid := Vector2.ZERO
	if rig != null and rig.cam != null:
		var sz := rig.vp_size()
		mid = Vector2(rig.target.x, rig.target.z)
		view = pow(rig.cam.size * maxf(1.35, 0.6 * sz.x / maxf(sz.y, 1.0)) + 1.5, 2.0)
	if rig != null and rig.zoom < 11.0:
		_near_at = Vector2(rig.target.x, rig.target.z)
		_near_r = pow(rig.zoom * 0.85 + 0.8, 2.0)
	if Eyes.on:
		_near_at = Vector2(Eyes.at.x, Eyes.at.z)
		_near_r = 25.0
	_crowd.clear()
	for l: Array[Unit] in _everyone:
		for u: Unit in l:
			u.seen = u.pos.distance_squared_to(mid) < view if not Eyes.on else Eyes.sees(u.node.position, 1.0, 0.3)   # (a margin: for how far one turns until the next look)
			u.near = u.node.visible and u.pos.distance_squared_to(_near_at) < _near_r
			if u.near:
				_crowd.append(u)
				if u.director != null:
					u.off = Vector2.ZERO
			elif u.off != Vector2.ZERO:
				u.off = Vector2.ZERO
	_index_crowd()
	# nobody walks through anybody: people on the move drift aside for whoever stands or comes in their way
	for u in _crowd:
		if u.director != null or u.rite != "":   # (hand in hand: nobody is nudged aside)
			continue
		var push := Vector2.ZERO
		if u.vel > 0.05 or not (u.state in STEADY):
			var neighbours: Array = _crowd if _crowd.size() < STRIP_THRESHOLD else _strips[clampi(floori(u.pos.x), 0, Terrain.N) + 1]
			var forward := Vector2.ZERO
			for m: Unit in neighbours:
				if m == u:
					continue
				var d := u.pos - m.pos
				var q := d.length_squared()
				if q > 0.7:
					continue
				if u.vel > 0.05 and forward == Vector2.ZERO:
					forward = Vector2(sin(u.node.rotation.y), cos(u.node.rotation.y))
				if u.vel > 0.05 and clock > u.hail and clock > m.hail and d.x * forward.x + d.y * forward.y < 0.0:
					_meet(u, m)
				if q > 0.16:
					continue
				var r := sqrt(q)
				if r < 0.01:
					d = Vector2(sin(u.serial * 2.4), cos(u.serial * 2.4))   # all round, not in a heap
					r = 0.01
				var share := 1.0 if m.vel < 0.05 else 0.6
				if u.vel > 0.05:   # to the side, not backwards
					var s := Vector2(-forward.y, forward.x)
					push += s * (1.0 if s.dot(d) >= 0.0 else -1.0) * (0.4 - r) * share
				else:
					push += d / r * (0.36 - minf(r, 0.36)) * 0.6
		u.off = u.off.move_toward(push.limit_length(0.24), dt * 0.7)
		if clock > u.glance:
			_look_about(u)

var _rice_t := 0.0
var _parted := {}                # fields whose rice has been parted round the people in it

## Close to the camera the rice bends aside for the people in it.
func _rice(dt: float) -> void:
	_rice_t -= dt
	if _rice_t > 0.0 or HEADLESS:
		return
	_rice_t = 0.12
	for b: Game.Bld in _parted.keys():
		if _near_r < 0.0 or not g.blds.has(b) or Vector2(b.i + 1.5, b.j + 1.5).distance_squared_to(_near_at) > _near_r + 9.0:
			if g.blds.has(b):
				g.part_rice(b, PackedVector2Array())
			_parted.erase(b)
	if _near_r < 0.0:
		return
	for b in g.blds:
		if b.id != "sawah" or Vector2(b.i + 1.5, b.j + 1.5).distance_squared_to(_near_at) > _near_r + 9.0:
			continue
		var who := PackedVector2Array()
		for u in _crowd:
			if u.pos.x > b.i - 0.3 and u.pos.x < b.i + 3.3 and u.pos.y > b.j - 0.3 and u.pos.y < b.j + 3.3:
				who.append(u.pos.snappedf(0.04))
		if _parted.get(b) != who or b.rice_stage != int(b.prog * 12.0):
			_parted[b] = who
			g.part_rice(b, who)

const STEADY := ["work", "ev_at", "ill_at", "post", "chore", "chop", "log", "yard", "sleep", "play", "tag", "school", "led", "lodge", "mk_at"]
const GAZE_DARK := 0.3      # how dark it must be before anybody goes to look at the lights on the water (DaySky.night)
const GAZE_ODDS := 0.3      # how often somebody with nothing to do then does
const GAZE_FAR := 10.0      # how far they will walk for it, tiles
const GAZE_STAY := [14.0, 26.0]   # seconds on the bank
const HAILING := ["stroll", "to_work", "ev_walk", "ev_out", "home", "idle", "rest", "go", "to_tree", "to_log"]

## Two people pass: they greet one another in their own way, or, with a load in the arms, just look and smile.
func _meet(u: Unit, m: Unit) -> void:
	if u.role == "lanun" or m.role == "lanun" or u.led or m.led or u.director != null or m.director != null or u.gr > 0.0 or m.gr > 0.0:
		return
	if u.pack != "" or m.pack != "":   # carry: whoever is setting a load down finishes that first
		return
	var free_u := u.state in HAILING and (u.role == "villager" or u.role == "kin")
	var free_m := (m.state in HAILING and (m.role == "villager" or m.role == "kin")) or m.state == "post"
	u.hail = clock + 30.0 + 25.0 * frac(u, 3)
	m.hail = clock + 30.0 + 25.0 * frac(m, 3)
	Chars.look(u.node, m.node.position + Vector3(0, 0.45, 0))
	Chars.look(m.node, u.node.position + Vector3(0, 0.45, 0))
	u.glance = clock + 2.2
	m.glance = clock + 2.2
	if free_u and free_m and not g.sky.raining:
		greet(u, m)

## Both stop for a moment and greet, each as is the custom of their community.
func greet(u: Unit, m: Unit, secs := 2.5) -> void:
	if g.customs.meet(u, m):   # the two have a custom of their own for this
		return
	for e: Array in [[u, m], [m, u]]:
		var x: Unit = e[0]
		x.gr = secs
		x.gm = e[1]
		x.at = 0.0
	if sfx != null and u.near:
		sfx.play_at("cloth", u.node.position, 0.15)

func _greeting(u: Unit, dt: float) -> void:
	u.gr -= dt
	u.vel = 0.0
	u.anim = u.rite if u.rite != "" else (u.chat if u.chat != "" else "greet")
	if u.gm != null and not u.gm.gone:
		_face(u, u.gm.pos - u.pos, dt)
	if u.gr <= 0.0:
		u.gm = null

## The eyes wander: to whoever is near, now and then to the one being followed, and back to one's own business.
func _look_about(u: Unit) -> void:
	var best: Unit = null
	if u != starred and starred != null and randf() < 0.3 and starred.pos.distance_squared_to(u.pos) < 6.0:
		best = starred
	elif randf() < 0.5:
		var bd := 2.6
		var f := Vector2(sin(u.node.rotation.y), cos(u.node.rotation.y))
		for m in _crowd:
			var d := m.pos - u.pos
			var q := d.length_squared()
			if m != u and q < bd and d.dot(f) > 0.0:
				bd = q
				best = m
	var r: Anim.Rig = u.node.get_meta(&"rig") if u.node.has_meta(&"rig") else null
	var minds := r != null and r.look_by == 3   # (something else has their attention)
	if best != null:
		if not minds:
			Chars.look(u.node, best.node.position + Vector3(0, 0.45 if best.age > 0 else 0.3, 0))
			if r != null:
				r.look_by = 2
		u.glance = clock + randf_range(1.0, 2.2)
	else:
		if not minds:
			Chars.look(u.node, null)
		u.glance = clock + randf_range(2.0, 6.0)

## Conversation on the shared clock: one speaks while the other listens; every so often both laugh. k = which of the two.
func said(seed_: int, k: int) -> String:
	var n := int(clock / 3.4 + (seed_ % 7) * 0.31)
	var h := absi((n * 7919 + seed_ * 104729) % 97)
	if h % 9 == 0:
		return "laugh"
	return "talk" if h % 2 == k % 2 else "listen"

## The sounds of what somebody nearby is doing, as the figure passes the right moment of the movement.
func _heard(u: Unit) -> void:
	var r: Anim.Rig = u.node.get_meta(&"rig")
	var a := u.sph
	u.sph = r.ph
	if a < 0.0 or sfx == null or a == r.ph or u.worn != u.anim:
		return
	if r.stride > 0.0:
		if r.vel > 0.1 and rig.zoom < 6.5 and (int(a * 2.0) != int(r.ph * 2.0)):
			sfx.play_at("footsteps_plank" if u.sl > 0.1 else "footsteps", u.node.position, 0.35)
		return
	var l: Array = Life.SOUND.get(u.anim, NO_SOUND)
	for e: Array in l:
		var p: float = e[0]
		if (a < p and p <= r.ph) or (r.ph < a - 0.5 and (p > a or p <= r.ph)):
			if e.size() > 3 and not sfx.chance(float(e[3])):
				continue   # (a sound that comes only now and then)
			sfx.play_at(e[1], u.node.position, float(e[2]) * 0.8)
			if u.anim == "splash" and e[1] == "net_splash" and rig.zoom < 14.0:   # (visitors at the beach: the same water as at the pool)
				Splash.of(g).hand(u.pos + Vector2(sin(u.node.rotation.y), cos(u.node.rotation.y)) * 0.18, Vector2.ZERO, 0.6)

const NO_SOUND := []

func _animate(u: Unit, dt: float) -> void:
	if u.tip_t > 0.0:
		_tipsy_stop(u, dt)
	if u.fighter:
		if not Fight.tick(self, u, dt):
			u.at += dt   # (held still on a blow: the pose waits too)
		if not u.animal and not u.lying:
			if u.parry > 0.0:
				u.anim = "parry" if u.gear == 0 else "parry_shield"
			elif u.reel > 0.0:
				u.anim = "flinch"
			elif u.swing >= 0.0:
				u.anim = u.swing_kind
			elif Fight.dodging(u) and u.anim == "guard":
				u.anim = "dodge"
				Chars.set_cue(u.node, Vector3(u.side, 1.0 if u.threat.animal else 0.6, 0))
	else:
		if u.threat != null or u.dodge != Vector2.ZERO:   # (nobody has touched him yet)
			Fight.dodge(u, dt)
		u.at += dt
	if u.animal:
		var moving := 0.0
		if u.pi < u.path.size() and not u.dead:
			moving = u.speed
		Chars.pose_animal(u.node, moving, u.at)
		if u.role == "tiger" and not HEADLESS:
			Fight.spring(u, dt)
		u.afloat = not g.terrain.ferry.is_empty() and _afloat(u)   # boats: a beast swims across
	else:
		var up := 0.0 if u.aboard else _floor(u) if (u.director == null or u.director == g.works or (u.director == g.day_life and u.lift == 0.0)) and (u.vel > 0.05 or (u.lift == 0.0 and u.beat == null and not u.lying)) else u.lift   # stand
		if u.shrink != 1.0 and not (u.state == "enter" or u.state == "exit"):
			_shrink(u, 1.0)   # called away in the doorway
		if u.state == "enter" or u.state == "exit":
			up = u.lift   # (the steps and the verandah of a house are not on the map of floors villagers walk)
		if u.eaves != null:
			up = Dry.feet(self, u)
		if u.perch_y > 0.0:
			up = maxf(up, _boards(u))   # on the way to a place behind the screen of the shadow play, or away from it
		if u.sl != up:
			u.sl = move_toward(u.sl, up, dt * 1.6)
		var drawn: bool = not HEADLESS and u.node.visible and (u.seen or Anim.in_photo(u.node.position))
		if u.pack != "" and (drawn or g.run == null) and not (u.pack_own and u.led) and u.state != "haul" and u.state != "bring" and not u.state.begins_with("thread_") and u.anim != "set_down" and u.anim != "lift_up" and u.role in ["villager", "clergy", "kin"]:
			u.pack = ""   # carry: set down (out of the picture too: who has something in hand is not sent for water, HomeWater._call; a short run goes as it always went)
		if drawn:   # nobody poses out of the picture
			if g.sky.raining and (u.anim == "walk" or u.anim == "stroll") and u.role != "clergy" and u.role != "lanun" and not (u.state in BEATING):
				u.anim = "rain_walk"
			if g.haz.level > 0.0 and (u.anim == "walk" or u.anim == "stroll" or u.anim == "rain_walk") and g.haz.under_at(u.pos):
				u.anim = "wade"   # through the flood water
			if u.tipsy > 0 and (u.anim == "walk" or u.anim == "stroll" or u.anim == "rain_walk"):   # tavern
				u.anim = u.tip_act if u.tip_t > 0.0 else "tipsy_walk"
			if u.anim == "walk" and u.near and u.role == "villager":
				u.anim = _gait(u)
			u.afloat = not u.aboard and not g.terrain.ferry.is_empty() and _afloat(u)   # boats
			if u.afloat:
				u.anim = "pole_boat" if u.vel > 0.05 or u.pi < u.path.size() else "idle"
			_dress(u)
			Chars.pose(u.node, u.anim if u.pack == "" and not u.dstep else StoreDoor.anim(u), clock if u.clocked else u.at)
			if u.near:
				_heard(u)
	_place(u)

## What is in people's hands and what stands before them: the goods being carried, or the things of the present beat.
## Looked up again only when something has changed.
func _dress(u: Unit) -> void:
	if u.role != "villager" and u.role != "clergy" and u.role != "kin":
		return
	var b := u.beat if u.state in BEATING else null
	if u.pack == u.worn_p and u.worn == u.anim and u.worn_b == b and u.worn_w == u.walking and u.hold == u.worn_h and u.state == u.worn_s and u.tipsy == u.worn_t and u.afloat == u.worn_f:
		return
	u.worn_f = u.afloat   # boats
	u.worn_p = u.pack
	u.worn_t = u.tipsy   # tavern
	u.worn = u.anim
	u.worn_b = b
	u.worn_w = u.walking
	u.worn_h = u.hold
	u.worn_s = u.state
	var n := u.node
	Chars.set_tidy(n, u.role == "villager" and (u.state.begins_with("mk_") or (u.state == "work" and u.work != null and not u.work.id in AFIELD)))
	u.clocked = (b != null and b.clk and not u.walking) or u.song or (u.tipsy > 0 and u.anim == "tuak_toast")   # (a table raises its cups together)
	var both := ""
	var head := ""
	var shoulder := ""
	var back := ""
	if u.pack != "" and not (u.afloat and g.moving.on() and u.state == "haul"):   # carry: the goods themselves, where they are borne (on a lane they lie in the sampan: Moving)
		match Cargo.slot(u.pack):
			"both": both = Cargo.item(u.pack)
			"head": head = Cargo.item(u.pack)
			"back": back = Cargo.item(u.pack)
			_: shoulder = Cargo.item(u.pack)
	if u.tipsy > 0:   # tavern
		head = "tipsy_cheeks"
	if b != null and not u.walking:
		Chars.set_item(n, "r", b.r)
		Chars.set_item(n, "l", b.l)
		Chars.set_item(n, "both", b.both)
		Chars.set_item(n, "head", b.head)
		Chars.set_item(n, "shoulder", b.shoulder)
		Chars.set_item(n, "prop", b.prop)
		Chars.set_item(n, "prop2", b.prop2)
		Chars.set_seat(n, b.seat)
		return
	if b != null:
		both = Cargo.item(Cargo.pack(b.load.trim_prefix("cargo_"), 0, 1)) if b.load.begins_with("cargo_") else b.load
		head = b.lh
	Chars.set_item(n, "r", "none" if u.wet else (u.hold if u.state in SEATED else ""))
	Chars.set_item(n, "l", "none" if u.wet else "")
	Chars.set_item(n, "both", both)
	Chars.set_item(n, "head", head)
	Chars.set_item(n, "shoulder", shoulder)
	Chars.set_item(n, "back", back)
	Chars.set_item(n, "prop", g.moving.sampan(_ferry_item(), u) if u.afloat else "")
	Chars.set_item(n, "prop2", "")
	Chars.set_seat(n, u.seat if u.state in SEATED else "")

## boats: is this one out on a lane between two landings (and not on a landing's pier)?
func _afloat(u: Unit) -> bool:
	return g.terrain.ferry.has(_tile(u.pos)) and Terrain.water_dist(u.pos.x, u.pos.y) < -0.1 and pier_at(u.pos) == null

## boats: the sampan somebody is poled across in, as a thing that stands about them (they stand a little aft of the middle).
func _ferry_item() -> String:
	if not _cargo.has("ferry_boat"):
		_cargo["ferry_boat"] = true
		Anim.register_item("ferry_boat", func() -> ArrayMesh:
			var out := ArrayMesh.new()
			var m = Later.of("rescue").sampan()
			for k in m.get_surface_count():
				var st := SurfaceTool.new()
				st.append_from(m, k, Transform3D(Basis(), Vector3(0, -0.035, 0.2)))
				st.set_material(m.surface_get_material(k))
				out = st.commit(out)
			return out, "prop")
	return "ferry_boat"

const AFIELD := ["tebang", "balak", "semaian", "sawah", "ladang", "kebun", "kandang", "perigi", "jeti", "pemburu", "lombong", "menara", "bomba"]   # where they work with the tool they carry
const SEATED := ["ev_at", "ill_at", "led"]
const BEATING := ["work", "yard", "lodge", "chore", "post", "chop", "play", "school", "led", "mk_go", "mk_at", "mk_home"]   # states in which a beat (see Life) is being played

# ---------- villagers: work by day, home at night ----------

func _villager(u: Unit, dt: float, night: bool) -> void:
	u.timer -= dt
	if u.tipsy > 0 and not off_hours:
		u.tipsy = 0   # slept off  # tavern
		u.tip_sick = false
		u.tip_t = 0.0
	if u.gr > 0.0:
		_greeting(u, dt)
		return
	var b := u.work
	if u.wt != 0 and g.homewater.drive(u, dt):   # out for the household's water (HomeWater)
		return
	# whoever is carrying goods finishes the delivery first, even at dusk
	if u.state == "haul":
		if u.bear == "carry_pair" and g.moving.lead_step(u, dt):   # two with one pole: waiting for the other, lifting (Moving)
			return
		if u.pause > 0.0:   # bending down for the load
			u.pause -= dt
			u.anim = "lift_up"
			return
		u.anim = u.bear
		if step(u, dt):
			_unload(u)
		return
	if u.state == "pair":   # the one behind of two with one pole (Moving)
		g.moving.rear_step(u, dt)
		return
	# on the way to collect goods for a carrying job (see job())
	if u.state == "pickup":
		u.anim = "walk"
		if night or u.src == null or u.dst == null or not g.blds.has(u.src) or not g.blds.has(u.dst):
			_unload(u)   # nothing in hand yet: the job is simply dropped
		elif step(u, dt):
			# A workshop can lose its last worker while a carrier is walking to the pile.
			# Leave uncollected ingredients available, just as Game.to_fetch does for a new trip.
			if u.dst.workers <= 0 and g.is_recipe(u.dst):
				_unload(u)
				return
			var got := g.pickup(u.src, u.cargo, u.want)
			if got > 0.0:
				_carry(u, u.src, u.cargo, got, u.dst)
			else:
				_unload(u)
		return
	# the sick are nursed day and night until they are well
	if u.ill > 0.0:
		u.node.visible = true
		_ill(u, dt)
		return
	var on := b != null and g.on_shift(b) and not on_holiday(u)   # their own working hours (a warung keeper's are late)
	if on and u.visit != null:
		_leave_place(u)
	if night and _up_late(u, on):   # tavern
		night = false
	elif u.tipsy > 0 and u.visit == null and not on and u.state != "ev_out":
		night = true   # that was enough for one evening: home and to bed
	if b != null and b.id == "pemburu" and ((not off_hours and not on_holiday(u)) or u.state == "fetch" or u.state == "bring" or u.state == "butcher"):
		u.node.visible = true
		_hunter(u, dt, b)
		return
	# (who is still on the way to bed goes there first: _morning would set them before their door, or leave them standing
	# in the middle of a step while others of the house are up. A Cabaran run goes as it always went.)
	if night and _early(u) and (g.run != null or not u.state in ["home", "dusk", "enter"]):
		_morning(u, dt)
		return
	if night:
		if u.state == "change":   # bedtime overtook them on the way home to change
			u.state = "home"
		if u.state != "home" and u.state != "sleep" and u.state != "dusk" and u.state != "enter":
			_leave_place(u)
			u.state = "home"
			u.lift = 0.0
			u.speed = D.WALK
			u.mate = null
			go(u, apart(u, _bed(u)))
		if u.state == "home":
			u.anim = "walk"
			if step(u, dt):
				u.state = "dusk"
				u.timer = randf_range(1.6, 3.4)
		elif u.state == "dusk":   # a last look at the sky
			u.anim = "look_up"
			_face(u, Vector2(0.4, 1.0), dt)
			if u.timer <= 0.0:
				if has_door(u.home) and not u.led:
					_enter(u)   # up the steps and in by the door
				else:
					u.state = "sleep"
					u.node.visible = u.home == null   # the homeless sleep in the open by the palace
		elif u.state == "enter":
			_entering(u, dt)
		else:
			u.anim = "sit"
		return
	if u.state == "exit":
		_exiting(u, dt)
		return
	if u.state == "change":   # home after work, to put on the good clothes (_wardrobe)
		u.anim = "walk"
		if step(u, dt):
			if has_door(u.home) and u.togs != u.garb:
				_enter(u)   # up the steps and in...
				u.swap = true
			else:
				u.state = "idle"
				u.timer = 0.5
		return
	if u.state == "enter" and u.swap:
		_entering(u, dt)
		return
	if u.state == "sleep" and not u.node.visible and has_door(u.home):
		_exit(u)   # out by the door and down the steps (...and out again in other clothes)
		return
	if u.state == "sleep" or u.state == "home" or u.state == "dusk" or u.state == "enter":
		u.node.visible = true
		u.state = "idle"
		u.lift = 0.0
		u.timer = randf_range(0.0, 3.0)
	if not on:
		_leisure(u, dt)   # the evening; the hours before a late shift; all day for those without a job
	elif D.B[b.id].get("fell", false):
		_woodcutter(u, dt, b)
	elif D.B[b.id].get("replant", false):
		_forester(u, dt, b)
	else:
		_worker(u, dt, b)

## The first to rise see to small things by their own door before the day's work begins: a stretch, the broom, the washing.
func _early(u: Unit) -> bool:
	return g.sky.t > 0.9 and u.home != null and g.sky.t > 0.93 + 0.032 * frac(u, 2)

func _morning(u: Unit, dt: float) -> void:
	if u.state != "chore":
		if u.state == "sleep" and u.timer > 0.0:
			return
		var up: Array[Unit] = []
		for m in folk:
			if m.state == "chore" and m.home == u.home:
				up.append(m)
		var at := Vector2.INF
		if up.size() < 3:
			for k in 8:   # each a place of their own before the house
				var q := open_near(g.door(u.home), 1.0 + 0.15 * k)
				var free := q != Vector2.INF
				for m in up:
					if free and m.path.size() > 0 and m.path[m.path.size() - 1].distance_to(q) < 0.7:
						free = false
				if free:
					at = q
					break
		if at == Vector2.INF:
			u.timer = 6.0   # enough of them are about already: a little longer in bed
			return
		_leave_place(u)
		u.state = "chore"
		u.node.visible = true
		u.lift = 0.0
		u.beat = null
		u.timer = 40.0
		var d := g.door(u.home)
		if u.pos.distance_squared_to(d) > 4.0:
			u.pos = d
		go(u, at)
		u.speed = D.WALK * 0.7
	if u.beat == null:
		u.anim = "walk"
		if step(u, dt):
			u.bk = u.serial + g.day
			u.beat = Life.chore(Life.MORNING, u.bk if u.bk % 3 != 0 else 0)
			u.bt = u.beat.secs
			u.walking = false
		return
	u.anim = u.beat.anim
	_face(u, Vector2(sin(u.beat.face), cos(u.beat.face)), dt)
	u.bt -= dt
	if u.bt <= 0.0:
		u.bk += 3
		u.beat = Life.chore(Life.MORNING, u.bk)
		u.bt = u.beat.secs

## Out of the rain: under the eaves of the nearest house.
func shelter(u: Unit) -> void:
	if Dry.send(self, u):
		return
	var best: Game.Bld = u.home
	var bd := u.pos.distance_squared_to(g.door(u.home)) if u.home != null else 1e9
	for b in g.blds:
		if b.id in ["rumah", "balai", "istana", "kedai", "gudang", "rumah_panjang", "warung"]:
			var d := u.pos.distance_squared_to(Vector2(b.i + b.w() * 0.5, b.j + b.d()))
			if d < bd:
				bd = d
				best = b
	u.state = "shelter"
	u.timer = randf_range(4.0, 9.0)
	if best == null:
		u.path = PackedVector2Array()
		return
	var p := g.door(best)
	go(u, p + Vector2(randf_range(-0.45, 0.45), 0.0))
	var mid := Vector2(best.i + best.w() * 0.5, best.j + best.d() * 0.5)
	u.path.append(apart(u, u.path[u.path.size() - 1] + (mid - p).normalized() * 0.32))   # stand
	u.speed = 1.25

func _sheltering(u: Unit, dt: float) -> void:
	if Dry.tick(self, u, dt):
		return
	if u.pi < u.path.size():
		u.anim = "run"
		step(u, dt)
		return
	u.anim = "shelter"
	_face(u, Vector2(0.5, 1.0), dt)
	if not g.sky.raining and u.timer <= 0.0:
		u.state = "idle"
		u.timer = randf_range(0.2, 2.0)
		u.speed = D.WALK

## Free time. In the evening (D.WORK_END .. D.SLEEP_AT) villagers go somewhere real — the warung, the night bazaar,
## the great hall's square, their place of worship, the garden — and then home. By day those without work run
## errands for the workshops, and otherwise stroll, chat and rest.
func _leisure(u: Unit, dt: float) -> void:
	if not (u.state in ["idle", "stroll", "chat", "rest", "ev_walk", "ev_at", "ev_out", "chore", "shelter", "gaze_go", "gaze", "look_go", "look", "mk_go", "mk_at", "mk_home"]):
		u.state = "idle"
		u.timer = randf_range(0.0, 2.5)
		u.lift = 0.0
		u.speed = D.WALK
		var on: Game.Bld = g.occ.get(_tile(u.pos))   # stand: out of the workshop first
		if on == null:
			on = pier_at(u.pos)
		if on != null and on.id != "jalan" and not D.flat(on.id):
			u.state = "ev_out"
			go(u, apart(u, g.door(on) + Vector2(randf_range(-0.6, 0.6), randf_range(0.0, 0.5))))
		u.foe = null
		u.mate = null
	match u.state:
		"chore":
			if u.timer <= 0.0 or g.sky.raining or (g.sky.t > 0.07 and g.sky.t < 0.9) or u.home == null:
				u.state = "idle"
				u.beat = null
				u.timer = 0.3
			else:
				_morning(u, dt)
		"shelter":
			_sheltering(u, dt)
		"ev_walk":
			u.anim = "stroll" if u.visit != null and u.visit.id == "pasar" and u.pos.y < u.visit.j + 3.0 else "walk"
			if u.visit == null or not g.blds.has(u.visit) or _guest(u.visit, u.place) != u:
				_leave_place(u)
				u.state = "idle"
				u.timer = 0.5
			elif step(u, dt):
				_arrive_place(u)
		"ev_at":
			_at_place(u, dt)
		"ev_out":
			u.anim = "walk"
			if step(u, dt):
				u.state = "idle"
				u.timer = randf_range(0.5, 2.0)
		_:
			if u.state == "idle" and u.timer <= 0.0:
				if g.homewater.send(u):   # the house jar is low: off for water
					return
				if g.phase() == "evening":
					if _go_out(u):
						return
				elif g.phase() == "sleep":   # an owl with the night before them (see _up_late)
					if _go_out(u):
						return
					u.owl_day = g.day    # nowhere to go after all: home
				elif u.work == null and _errand(u):
					return
				elif u.work != null and _stock_up(u):   # tavern
					return
				if g.sky.raining:
					shelter(u)
					return
			_idler(u, dt)

# ---------- the door of the house ----------

const DOOR_PACE := 0.62     # how fast one goes on the steps and the verandah, times a walk
const DOOR_HOLD := 0.8      # seconds at the door, opening or shutting it
const DOOR_SMALL := 0.6     # people are drawn larger than their houses: through the door they go a little smaller
var _ajar: Array[Game.Bld] = []   # houses whose door is open or moving
var _porters: Array[Unit] = []    # carry: carriers drawn at a store's hatch (StoreDoor)

## Does this house have a door that opens (a family house, whole and standing)?
func has_door(b: Game.Bld) -> bool:
	return b != null and g.blds.has(b) and not b.leaves.is_empty() and b.woe == ""

## Somebody holds the door of a house open for a while yet.
func hold_door(b: Game.Bld, secs: float) -> void:
	if b.ajar_t <= 0.0 and b.ajar <= 0.0:
		sfx.play_at("creak", b.center(), 0.35)
	b.ajar_t = maxf(b.ajar_t, secs)
	if not _ajar.has(b):
		_ajar.append(b)

func _shrink(u: Unit, k: float) -> void:
	if k != u.shrink:
		u.node.scale *= k / u.shrink
		u.shrink = k

func _doors(dt: float) -> void:
	for k in range(_ajar.size() - 1, -1, -1):
		var b := _ajar[k]
		b.ajar_t -= dt
		b.ajar = move_toward(b.ajar, 1.0 if b.ajar_t > 0.0 else 0.0, dt * 2.8)
		if g.blds.has(b) and not b.leaves.is_empty() and is_instance_valid(b.leaves[0]):
			g.swing(b)
		if b.ajar <= 0.0 and b.ajar_t <= 0.0:
			_ajar.remove_at(k)

## The places of the way in, on the map: the foot of the steps, their head, before the door, and just inside it.
func _door_way(b: Game.Bld) -> Array[Vector2]:
	var dd := Models.rumah_door(b.lvl, b.variant)
	var x: float = dd["x"]
	return [_world(b, x, float(dd["pz"]) + Models.STAIR_RUN + 0.1), _world(b, x, float(dd["pz"]) - 0.05), _world(b, x, float(dd["z"]) + 0.12), _world(b, x, float(dd["z"]) - 0.06)]

## How high the feet are on that way: the ground, the steps, the floor of the verandah.
func _door_lift(b: Game.Bld, p: Vector2) -> float:
	var dd := Models.rumah_door(b.lvl, b.variant)
	var z := _local(b, p).y
	return float(dd["y"]) * clampf((float(dd["pz"]) + Models.STAIR_RUN - z) / Models.STAIR_RUN, 0.0, 1.0)

func _enter(u: Unit) -> void:
	var w := _door_way(u.home)
	u.state = "enter"
	u.door = 0
	u.speed = D.WALK * DOOR_PACE
	u.path = PackedVector2Array([w[0], w[1], w[2]])
	u.pi = 0

func _entering(u: Unit, dt: float) -> void:
	var b := u.home
	if not has_door(b):
		u.state = "sleep"
		u.lift = 0.0
		u.node.visible = false
		return
	var w := _door_way(b)
	match u.door:
		0:   # up the steps and across the verandah
			u.anim = "walk"
			if step(u, dt):
				u.door = 1
				u.timer = DOOR_HOLD if b.ajar < 0.5 else 0.15   # (somebody has just gone in before them)
		1:   # the door
			u.anim = "door_open" if b.ajar < 0.9 or u.timer > 0.3 else "idle"
			_face(u, w[3] - w[2], dt)
			if u.timer < DOOR_HOLD * 0.62:
				hold_door(b, 1.2)
			if u.timer <= 0.0:
				u.door = 2
				u.path = PackedVector2Array([w[3]])
				u.pi = 0
		_:   # in
			u.anim = "walk"
			hold_door(b, 0.3)
			_shrink(u, lerpf(DOOR_SMALL, 1.0, clampf(u.pos.distance_to(w[3]) / w[2].distance_to(w[3]), 0.0, 1.0)))
			if step(u, dt):
				u.state = "sleep"
				u.node.visible = false
				_shrink(u, 1.0)
				u.pos = g.door(b)
				u.lift = 0.0
				u.sl = 0.0
				return
	u.lift = _door_lift(b, u.pos)

func _exit(u: Unit) -> void:
	var b := u.home
	var w := _door_way(b)
	u.swap = false
	if u.garb != "" or u.togs != "":
		_change(u, true)   # dressed for the hour behind the door
	u.state = "exit"
	u.door = 0
	u.pos = w[3]
	u.lift = _door_lift(b, u.pos)
	u.sl = u.lift
	u.node.rotation.y = yaw(w[2] - w[3])
	u.node.visible = true
	u.speed = D.WALK * DOOR_PACE
	u.vel = 0.0
	u.path = PackedVector2Array([w[2]])
	u.pi = 0
	u.timer = randf_range(0.0, 1.2)   # the family does not come out all at once
	hold_door(b, u.timer + 1.2)

func _exiting(u: Unit, dt: float) -> void:
	var b := u.home
	if not has_door(b):
		u.state = "idle"
		u.lift = 0.0
		u.timer = 0.5
		return
	var w := _door_way(b)
	match u.door:
		0:   # out on the verandah
			u.anim = "idle" if u.timer > 0.0 else "walk"
			u.node.visible = u.timer <= 0.0
			if u.timer > 0.0:
				return
			hold_door(b, 0.3)
			_shrink(u, lerpf(DOOR_SMALL, 1.0, clampf(u.pos.distance_to(w[3]) / w[2].distance_to(w[3]), 0.0, 1.0)))
			if step(u, dt):
				_shrink(u, 1.0)
				u.door = 1
				u.timer = DOOR_HOLD
		1:   # the door shut behind them
			u.anim = "door_close"
			_face(u, w[3] - w[2], dt)
			if u.timer <= 0.0:
				u.door = 2
				u.path = PackedVector2Array([w[1], w[0]])
				u.pi = 0
		_:   # down the steps
			u.anim = "walk"
			if step(u, dt):
				u.state = "idle"
				u.lift = 0.0
				u.speed = D.WALK
				u.timer = randf_range(0.0, 2.0)
				return
	u.lift = _door_lift(b, u.pos)

## Where a villager spends the night: the door of their house, or a spot before the palace.
func _bed(u: Unit) -> Vector2:
	if u.home != null:
		return g.door(u.home)
	var ist := g.find("istana")
	var p := g.door(ist) if ist != null else u.pos
	return p + Vector2(randf_range(-1.6, 1.6), randf_range(0.2, 1.0))

## Wake someone whose bed has changed in the middle of the night so that they walk to the new one.
func _rouse(u: Unit) -> void:
	if u.state == "sleep" or u.state == "home":
		u.state = "idle"
		u.timer = 0.0
		u.node.visible = true
	elif g.run == null:   # (a Cabaran run goes as it always went)
		rehouse(u)

## Somebody at the door of a house that is no longer there, or no longer theirs, stands on the ground again and finds the
## new way: from the old steps they would walk through the air to the new door.
func rehouse(u: Unit) -> void:
	if u.state in ["home", "dusk", "enter", "exit", "change"]:
		u.state = "idle"
		u.timer = 0.0
		u.lift = 0.0
		u.swap = false
		u.path = PackedVector2Array()
		u.pi = 0
		u.node.visible = true

## Leaving a job: anything in their arms goes straight into storage.
func _quit(u: Unit) -> void:
	if u.wt != 0:   # out for the household's water (HomeWater): that is not the job's, they finish the walk
		u.work = null
		u.foe = null
		return
	_drop_load(u)
	u.work = null
	u.foe = null
	u.speed = D.WALK
	if u.ill > 0.0:
		return   # the sick stay where they are being nursed
	u.lift = 0.0
	if u.state != "sleep" and u.state != "home":
		u.state = "idle"
		u.timer = 0.0

func _drop_load(u: Unit) -> void:
	if u.wt != 0:
		g.homewater.let_go(u)   # (water for the house goes into its jar)
	if u.loot > 0.0:
		var r := u.cargo if u.cargo != "" else "daging"
		g.dropoff(u.src if u.src != null and g.blds.has(u.src) else null, u.dst, r, u.loot, Vector3(u.pos.x, 1.0, u.pos.y))
	u.loot = 0.0
	u.want = 0.0
	u.cargo = ""
	u.pack = ""
	u.pack_own = false
	u.src = null
	u.dst = null

func _unload(u: Unit) -> void:
	var shop := u.src
	var store := u.dst
	var had := u.loot > 0.0
	var pk := u.pack
	_drop_load(u)
	if had:
		u.pack = pk   # carry: in the hands until it stands on the ground
	u.state = "idle"
	u.timer = randf_range(0.35, 0.65)
	if had:
		u.pause = u.timer   # setting it down
		u.anim = "set_down"   # carry: at once, so that the load is not gone for the one frame between
	# back from the stores with something for the workshop, when it is running low: one walk, two loads
	if had and shop != null and shop == u.work and store != null and g.blds.has(store) and D.is_store(store.id) and g.blds.has(shop):
		var f := g.to_fetch(shop)
		if not f.is_empty() and g.piles.source(shop, f[0], f[1]) == store:
			job(u, store, shop, f[0], f[1], true)

## Pick up a finished batch from the site's stock and set off for the drop-off. False if there is nothing to take
## or the stores have no room for it.
func _take_load(u: Unit, b: Game.Bld) -> bool:
	var q := g.load_of(b)
	if q <= 0.0:
		return false
	var r := g.out_res(b)
	if r != "emas" and float(g.res[r]) >= g.cap - 0.5:
		return false
	var drop := b.drop if b.drop != null and g.blds.has(b.drop) else g.drop_for(u.pos, r)
	if drop == null:
		return false
	drop = g.moving.landing_for(b, r, drop)   # logs: to a Log Landing on the river, when that is the nearer way (Moving)
	if not job(u, b, drop, r, q, true):
		return false
	g.moving.sling(u, b, r)   # heavy goods: with a workmate at the other end of a pole, when one is free (Moving)
	return true

## A woodcutter or a hunter between two trips: goods lie at their own building and something asks for them
## (SiteStock): they take a proper load to the stores. False if nothing is to be taken.
func _from_pile(u: Unit, b: Game.Bld) -> bool:
	var q := g.load_of(b)
	if q <= 0.0 or _fetching(b):
		return false
	var r = g.piles.good(b)
	if float(g.res[r]) >= g.cap - 0.5:
		return false
	var drop := b.drop if b.drop != null and g.blds.has(b.drop) else g.drop_for(u.pos, r)
	if drop == null:
		return false
	drop = g.moving.landing_for(b, r, drop)   # (Moving: the Log Landing)
	return job(u, b, drop, r, q, u.pos.distance_to(g.door(b)) < 0.9)

## A carrying job, the same for every kind of trip: take `n` of resource `r` at building `from` and bring it to
## building `to`. `from` and `to` may be any building: a store (palace, granary) stands for the town's stores, any
## other building for its own stock. With `at_hand` the villager is already standing at `from` and loads at once;
## otherwise they first walk to its door (state "pickup"), then carry (state "haul"). False if there is nothing to take.
func job(u: Unit, from: Game.Bld, to: Game.Bld, r: String, n: float, at_hand := false) -> bool:
	if from == null or to == null or n <= 0.0:
		return false
	if at_hand:
		var got := g.pickup(from, r, n)
		if got <= 0.0:
			return false
		_carry(u, from, r, got, to)
		return true
	u.src = from
	u.dst = to
	u.cargo = r
	u.want = n
	u.loot = 0.0
	u.state = "pickup"
	u.lift = 0.0
	u.speed = D.WALK
	go(u, g.door(from) + Vector2(randf_range(-0.2, 0.2), randf_range(0.0, 0.2)))
	return true

## Goods in the arms, on the way to a building's door.
func _carry(u: Unit, from: Game.Bld, r: String, n: float, drop: Game.Bld) -> void:
	u.loot = n
	u.cargo = r
	u.src = from
	u.dst = drop
	u.state = "haul"
	u.lift = 0.0
	u.speed = D.WALK
	u.pause = 0.45
	u.beat = null
	u.walking = false
	# what it looks like and how it is borne, as one is used to (Cargo)
	u.pack = Cargo.take(r, from.id if from != null else "", n, u.fem, u.serial, from != null and from == u.work, u.comm if g.moving.on() else "")
	u.pack_own = false
	u.bear = Cargo.bear(u.pack)
	go(u, apart(u, g.door(drop) + Vector2(randf_range(-0.25, 0.25), randf_range(-0.1, 0.2))))

func _worker(u: Unit, dt: float, b: Game.Bld) -> void:
	match u.state:
		"idle":
			u.anim = "idle" if u.pause <= 0.0 else "set_down"
			u.pause -= dt
			if u.timer <= 0.0:
				u.state = "to_work"
				u.lift = 0.0
				go(u, g.door(b))
		"to_work":
			u.anim = "walk"
			if step(u, dt):
				_begin_work(u)
		"work_walk":
			u.anim = "walk"
			if step(u, dt):
				u.state = "work"
				u.lift = u.perch_y
		"work":
			b.active += 1
			b.eff += _pace(u) * float(ROAMING.get(b.id, 1.0))
			if not g.day_life.spared(u, b) and _take_load(u, b):
				return
			if b.id == "tenun" and ClothScene.sets_off(self, u, b):   # a ship is in: down to the jetty for bright thread
				return
			if b.id == Later.of("cloth_stall").ID and g.stall.keeps(u, b):   # (a ship is in: to the jetty for fine cloth; or somebody is being served)
				if u.state == "work":
					_play(u, b, dt)
				return
			# ingredients running low: one of the workers goes to the stores for them
			if b.fetch_t <= 0.0 and b.from != null:
				b.fetch_t = 1.5
				var f := g.to_fetch(b)
				if not f.is_empty() and job(u, g.piles.source(b, f[0], f[1]), b, f[0], f[1]):   # (from the maker's pile when it is near)
					return
			var why := ("guest" if g.homewater.drawing(b) else "") if b.id == "perigi" else b.idle_reason if b.idle_reason in ["no_input", "stock_full", "store_full", "enough"] else ""
			if why != u.why or (why == "" and MetalScene.AT.has(b.id) and u.beats != _work(u, b)):   # (the smithy has gone over to charcoal, the mine to ore)
				if why == "guest" and why != u.why:   # (broken off in the middle of a way round the shaft: that way is done with)
					u.path = PackedVector2Array()
					u.pi = 0
				_routine(u, b, why)
			if g.day_life.rest(u, b, dt):   # at noon, in the shade, a few of the crew at a time (counted as at work above: it costs nothing)
				return
			_play(u, b, dt)
		"thread_go", "thread_quay", "thread_off", "thread_home":
			if b.id == Later.of("cloth_stall").ID:
				g.stall.errand(u, b, dt)
			else:
				ClothScene.errand(self, u, b, dt)
		_:
			u.state = "idle"
			u.timer = 0.0

# In the fields people are on the move a small part of the time; what that costs is counted here, so that a day's work yields
# what it always did however the routines are written.
const ROAMING := {"sawah": 0.95, "kebun": 0.975, "kandang": 0.98, "lombong": 0.98, "ladang": 0.985}

# ---------- routines (see Life) ----------

## Take up the routine for this place and this state of affairs, where it was left off.
func _routine(u: Unit, b: Game.Bld, why: String) -> void:
	u.why = why
	u.beats = _work(u, b) if why == "" else Life.idle("stock_full" if why == "store_full" else why, u.slot)
	u.bk = (u.serial + u.bout) % u.beats.size() - 1
	_next_beat(u, b)

## The working routine of this place as it works just now: its usual one, or that of its better way (MetalScene.other).
func _work(u: Unit, b: Game.Bld) -> Array:
	return Life.work(b.id, b.lvl, u.slot, MetalScene.AT.has(b.id) and MetalScene.other(g, b))

## On to the next beat that can be done now.
func _next_beat(u: Unit, b: Game.Bld) -> void:
	var n := u.beats.size()
	# a short rest in the middle of the day for some, at their place of work (it counts as work, like any pause between beats)
	if u.why == "" and u.rested != g.day and not off_hours and g.sky.t > 0.17 and g.sky.t < 0.27 and u.state == "work":
		u.rested = g.day
		if (u.serial + g.day) % 3 == 0:
			_start_beat(u, b, Life.chore(Life.NOON, u.serial + g.day))
			return
	for k in n:
		u.bk = (u.bk + 1) % n
		var q: Life.Beat = u.beats[u.bk]
		if q.at != "" and q.at != Life.stage(b.id, b.prog):
			continue
		if q.need != "" and not _met(u, b, q.need):
			continue
		_start_beat(u, b, q)
		return
	_start_beat(u, b, u.beats[0])

func _met(u: Unit, b: Game.Bld, need: String) -> bool:
	if need.begins_with("!"):
		return not _met(u, b, need.substr(1))
	if need == "@guest":
		return guests(b) > 0
	if need == "@pupil":
		return kith.pupils(b) > 0
	for m in folk:
		if m != u and m.work == b and m.state == "work" and not m.walking and m.beat != null and m.beat.anim == need:
			return true
	return false

func _start_beat(u: Unit, b: Game.Bld, q: Life.Beat) -> void:
	u.beat = q
	if not q.here:
		u.perch_y = q.y
	u.bt = q.secs * (0.9 + 0.2 * randf())
	if q.clk:
		u.bt = q.secs
	if q.turn:
		u.face = _dir(b, q.face)
	if q.here and u.walking and u.pi < u.path.size():
		return   # stand: called to rest on the way: they finish the way first
	u.walking = false
	if q.here:
		u.vel = 0.0
	if not q.here:
		var p := _world(b, q.x, q.z)
		if p.distance_squared_to(u.pos) > 0.006:
			u.walking = true
			u.path = indoors(b, u.pos, p)   # stand
			u.pi = 0

## Play the present beat: cross over to its place, do it, go on to the next.
func _play(u: Unit, b: Game.Bld, dt: float) -> void:
	var q := u.beat
	if q == null:
		_routine(u, b, u.why)
		return
	if b.id == "sawah" and b.lvl >= 2 and Kerbau.drive(self, u, b, dt):   # behind the plough while the buffalo draws it
		return
	if u.walking:
		u.anim = q.go
		u.speed = D.WALK * 0.62
		if step(u, dt):
			u.walking = false
			u.lift = u.perch_y
		elif absf(u.lift - u.perch_y) > 0.001 and (u.path[u.path.size() - 1] - u.pos).length_squared() < 0.09:
			u.lift = u.perch_y
		return
	u.lift = u.perch_y
	u.anim = q.anim if b.id != "kandang" else ("walk" if Later.of("pen_beast").walking_back(u, b) else Later.of("pen_beast").shown(u, b, q.anim))   # with the pen's buffalo, or a chore without it
	if q.anim == "harvest" and q.at == "ripe":   # with the sickle, or ear by ear with the knife in the palm
		u.anim = AnimsRice.harvest_of(u.comm)
	if q.turn or u.face != Vector2.ZERO:
		_face(u, u.face, dt)
	u.bt -= dt
	if u.bt <= 0.0:
		_next_beat(u, b)
	elif q.need != "" and u.bt < q.secs - 1.5 and not _met(u, b, q.need):
		_next_beat(u, b)   # the workmate has gone off with a load
	elif q.at != "" and Life.STAGES.has(b.id) and u.why == "" and q.at != Life.stage(b.id, b.prog):
		_next_beat(u, b)   # the batch has gone on to its next step: so do they

## How fast this villager works compared with the rest: the faithful of the mosque work a little faster.
func _pace(u: Unit) -> float:
	return 1.0 + (g.effect("work") if u.comm == "melayu" else 0.0)

## From the door to one's place in the building (the first beat of the routine).
func _begin_work(u: Unit) -> void:
	var b := u.work
	if b == null:
		u.state = "idle"
		return
	u.bout += 1
	u.seat = ""
	u.hold = ""
	u.face = Vector2.ZERO
	_routine(u, b, "")
	u.state = "work_walk"
	u.speed = D.WALK
	u.walking = false
	var q := u.beat
	if q.here:
		u.perch_y = q.y
	u.path = indoors(b, u.pos, _world(b, q.x, q.z) if not q.here else _spot_of(b, u))   # stand
	u.pi = 0

## Somewhere to stand for a beat that names no place: that of the last beat that did.
func _spot_of(b: Game.Bld, u: Unit) -> Vector2:
	var n := u.beats.size()
	for k in n:
		var q: Life.Beat = u.beats[posmod(u.bk - k, n)]
		if not q.here:
			if u.face == Vector2.ZERO and q.turn:
				u.face = _dir(b, q.face)
			return _world(b, q.x, q.z)
	return _world(b, b.plan().x * 0.5, b.plan().y - 0.2)   # tools

## Woodcutters: walk to the nearest trees at the jungle's edge, cut a load, carry it to storage, come back.
func _woodcutter(u: Unit, dt: float, b: Game.Bld) -> void:
	match u.state:
		"idle":
			u.anim = "idle" if u.pause <= 0.0 else "set_down"
			u.pause -= dt
			if u.timer <= 0.0:
				if _from_pile(u, b):
					return
				if g.run == null and _next_cut(u, b):
					return
				var t := g.find_tree(b)
				var st := g.tree_stand(t, u.slot) if t.x >= 0 else Vector2i(-1, -1)
				if st.x < 0:
					u.state = "to_work"   # nothing left to fell: wait in the yard
					go(u, g.door(b))
				else:
					u.tree = t
					u.state = "to_tree"
					go(u, _stand_by(t, st, u), true)   # stand
		"to_tree":
			u.anim = "walk"
			if step(u, dt):
				if g.is_tree(u.tree.x, u.tree.y):
					u.state = "chop"
					u.timer = (D.CHOP_TIME - LIFTING) / (g.work_mult() * _pace(u))
					if g.run == null:   # one round, one tree (in the short runs a load is cut from it at a time)
						u.timer = g.felling.round_secs(u.tree, g.work_mult() * _pace(u))
						u.span = u.timer
					u.beat = null
					u.face = _trunk(u.tree) - u.pos
				else:
					u.state = "idle"   # a workmate brought it down first
					u.timer = 0.2
		"chop":
			b.active += 1
			b.eff += _pace(u)
			_face(u, u.face, dt)
			if not g.is_tree(u.tree.x, u.tree.y):
				u.state = "idle"
				u.timer = 0.2
				return
			# the stance, the blows, a hand across the brow, and on the last load the call and the tree coming down (Felling)
			u.anim = g.felling.pose(u, u.tree, u.timer)
			if u.timer <= 0.0 and g.run == null:
				g.logs.fell(u, u.tree, u.span, g.work_mult() * _pace(u))
				if not _next_cut(u, b):
					u.state = "idle"
			elif u.timer <= 0.0:
				var r := g.out_res(b)
				var n := g.batch(b)
				if g.chop(u.tree):
					g.felling.down(u.tree, u)
				_carry(u, b, r, n, b if g.piles.goes_home(b, r, n, not g.woods.at_hand(b, u.tree)) else g.moving.landing_for(b, r, g.drop_for(u.pos, r)))   # (home onto the camp's pile when the stores have plenty)
		"to_log":
			u.anim = "walk"
			if step(u, dt):
				if g.logs.lying.has(u.tree):
					u.state = "log"
					u.timer = g.day_life.log_secs(u, b, g.logs.work(u.tree, b) / (g.work_mult() * _pace(u)))
					u.beat = null
					u.face = g.logs.place(u.tree) - u.pos
				else:
					u.state = "idle"
					u.timer = 0.2
		"log":   # a load of the felled tree is cut to length, or only made ready, and shouldered
			b.active += 1
			b.eff += _pace(u)
			_face(u, u.face, dt)
			u.anim = g.day_life.by_logs(u, "saw_log" if g.logs.work(u.tree, b) > LyingLogs.SAWING else "squat")
			if u.timer <= 0.0:
				if not g.logs.take(u.tree):
					u.state = "idle"
					return
				var r := g.out_res(b)
				var n := g.batch(b)
				_carry(u, b, r, n, b if g.piles.goes_home(b, r, n, not g.woods.at_hand(b, u.tree)) else g.moving.landing_for(b, r, g.drop_for(u.pos, r)))
		"to_work":
			u.anim = "walk"
			if step(u, dt):
				_begin_work(u)
		"work_walk":
			u.anim = "walk"
			if step(u, dt):
				u.state = "yard"
				u.timer = randf_range(5.0, 8.0)
		"yard":
			_play(u, b, dt)
			if u.timer <= 0.0:
				u.state = "idle"
				u.timer = 0.0
				if g.find_tree(b).x < 0:
					u.state = "yard"
					u.timer = randf_range(5.0, 8.0)
		_:
			u.state = "idle"
			u.timer = 0.0

## Off to the next tree or the logs of one that is down (LyingLogs.next); false if there is neither.
func _next_cut(u: Unit, b: Game.Bld) -> bool:
	var what = g.logs.next(u, b)
	if what.is_empty():
		return false
	var t: Vector2i = what[1]
	if what[0] == "log":
		u.tree = t
		u.state = "to_log"
		go(u, g.logs.stand_by(t, u, b), true)
		return true
	var st := g.tree_stand(t, u.slot)
	if st.x < 0:
		return false
	u.tree = t
	u.state = "to_tree"
	go(u, _stand_by(t, st, u), true)
	return true

## The nursery's people: a basket of saplings on the back out to the nearest bare clearing, each one set in the
## ground and watered, and back for more; with nothing to replant, the seed beds in the yard.
func _forester(u: Unit, dt: float, b: Game.Bld) -> void:
	match u.state:
		"idle":
			u.anim = "idle"
			if u.timer <= 0.0:
				var taken: Array = []
				for v in folk:
					if v != u and v.work != null and v.tree.x >= 0 and (v.state == "to_plant" or v.state == "planting") and D.B[v.work.id].get("replant", false):
						taken.append(v.tree)
				var t := g.find_clearing(b, taken)
				if t.x < 0:
					u.tree = Vector2i(-1, -1)
					u.state = "to_work"   # every clearing is planted: the seed beds
					go(u, g.door(b))
				else:
					u.tree = t
					u.state = "to_plant"
					u.sown = 0
					go(u, _plot(t, 0), true)
		"to_plant":
			u.anim = "carry"
			if step(u, dt):
				if g.cleared.has(u.tree) and not g.planted.has(u.tree) and not g.occ.has(u.tree):
					u.state = "planting"
					u.timer = D.PLANT_TIME / (g.work_mult() * _pace(u))
					u.span = u.timer
					u.beat = null
				else:
					u.state = "idle"   # paved or grown over meanwhile
					u.timer = 0.2
		"planting":
			b.active += 1
			b.eff += _pace(u)
			# three saplings to a clearing: each is set, then watered; a hand across the brow at the end
			var k := 1.0 - u.timer / maxf(0.1, u.span)
			var n := mini(2, int(k * 3.0))
			var part := fposmod(k * 3.0, 1.0)
			if n != u.sown and not u.walking:
				u.sown = n
				u.walking = true
				go(u, _plot(u.tree, n), true)
			if u.walking:
				u.anim = "carry"
				u.timer += dt   # the steps between the saplings are not planting time
				if step(u, dt):
					u.walking = false
			else:
				u.anim = "plant" if part < 0.62 else ("water_plants" if k < 0.93 else "wipe_brow")
				_face(u, Vector2(u.tree.x + 0.5, u.tree.y + 0.5) - u.pos, dt)
			if u.timer <= 0.0:
				u.walking = false
				g.plant(u.tree)
				u.tree = Vector2i(-1, -1)
				u.state = "idle"
				u.timer = 0.6
		"to_work":
			u.anim = "walk"
			if step(u, dt):
				_begin_work(u)
		"work_walk":
			u.anim = "walk"
			if step(u, dt):
				u.state = "yard"
				u.timer = randf_range(7.0, 11.0)
		"yard":
			_play(u, b, dt)
			if u.timer <= 0.0:
				u.state = "idle"
				u.timer = 0.0
				if g.find_clearing(b).x < 0:
					u.state = "yard"
					u.timer = randf_range(7.0, 11.0)
		_:
			u.state = "idle"
			u.timer = 0.0

## Where the k-th sapling of a clearing goes in: three spots round the old stump, clear of it.
func _plot(t: Vector2i, k: int) -> Vector2:
	var a := 0.9 + k * TAU / 3.0 + (t.x * 7 + t.y * 13) % 5 * 0.3
	return Vector2(t.x + 0.5, t.y + 0.5) + Vector2(cos(a), sin(a)) * 0.27

const LIFTING := 2.4   # what bending for the log, setting it down and going round the tree take now: a day still yields as many loads as before

## The trunk to be cut on a tile of trees.
func _trunk(t: Vector2i) -> Vector2:   # stand
	return g.terrain.trunk(t.x, t.y)[0]

const AXE := 0.3   # from the feet to where the blade bites

## At the trunk, the length of the axe away, where neither a stone nor another trunk, a wall or the water is in the way: to the left or
## the right of it as the camera sees it, so that neither hides the other; each workmate on another side.
func _stand_by(t: Vector2i, st: Vector2i, u: Unit) -> Vector2:   # stand
	var slot := u.slot
	var here := PackedVector2Array()   # those of another camp at the same tree
	for v in folk:
		if v != u and v.state in ["to_tree", "chop"] and v.pos.distance_squared_to(Vector2(t.x + 0.5, t.y + 0.5)) < 100.0:
			here.append(v.pos if v.pi >= v.path.size() else v.path[v.path.size() - 1])
	var tr: Array = g.terrain.trunk(t.x, t.y)
	var c: Vector2 = tr[0]
	var ok: Array = []
	for k in 24:
		var d := Vector2(sin(k * TAU / 24.0), cos(k * TAU / 24.0))
		var p := c + d * g.terrain.trunk_reach(t.x, t.y, d, AXE - 0.02, 0.17)
		var q := _tile(p)
		if not g.terrain.walkable(q.x, q.y) or g.occ.has(q) or Terrain.water_dist(p.x, p.y) < 0.15:
			continue
		var bad := 0.0
		for o in here:
			if o.distance_to(p) < 0.28:
				bad += 2.0
		for e: Array in g.terrain.bars(p, 0.17):
			if (e[0] as Vector2).distance_to(c) > 0.02:
				bad += 1.0 + float(e[1])
		for e: Array in g.terrain.bars(p - d * AXE, 0.04):   # nor in the way of the axe
			if (e[0] as Vector2).distance_to(c) > 0.02:
				bad += 0.5
		# seen from the camera: beside it (or before it, on the way there)
		ok.append([bad * 3.0 + absf(d.x + d.y) * 0.5 + (0.4 if d.x + d.y < -0.5 else 0.0) + p.distance_to(Vector2(st.x + 0.5, st.y + 0.5)) * 0.35, p])
	ok.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	var got := PackedVector2Array()
	for near: float in [0.42, 0.3, 0.22]:
		got.clear()
		for e: Array in ok:
			var room := true
			for p in got:
				room = room and p.distance_to(e[1]) > near
			if room:
				got.append(e[1])
				if got.size() > slot:
					return e[1]
	return got[slot % got.size()] if not got.is_empty() else Vector2(st.x + 0.5, st.y + 0.5)

## Villagers without a job stroll about the kampung, rest, or stop to chat with one another.
func _idler(u: Unit, dt: float) -> void:
	match u.state:
		"idle":
			u.anim = "set_down" if u.pack != "" and u.pause > 0.0 and u.timer > 0.0 else "idle"   # carry: the load is put down first
			if u.timer <= 0.0:
				var r := randf()
				if crowd.call_over(u):
					return
				if g.sky.night > GAZE_DARK and not g.sky.raining and g.phase() != "work" and randf() < GAZE_ODDS and _to_water(u):
					return
				var m: Unit = _chat_mate(u) if r < 0.3 else null
				if m != null:
					u.mate = m
					u.state = "stroll"
					var d := (u.pos - m.pos).normalized() if u.pos.distance_to(m.pos) > 0.1 else Vector2(1, 0)
					go(u, apart(u, m.pos + d * 0.5))
				elif r > 0.82:
					u.state = "rest"
					u.timer = randf_range(6.0, 12.0)
				else:
					u.mate = null
					u.state = "stroll"
					var places: Array[Game.Bld] = []
					for b in g.blds:
						if b.id in ["istana", "rumah", "taman", "perigi", "pelita", "kelapa", "gudang", "kedai", "rumah_panjang", "balai", "masjid", "tokong", "kuil", "kaamatan", "gawai"]:
							places.append(b)
					var b: Game.Bld = places[randi() % places.size()] if not places.is_empty() else g.blds[randi() % g.blds.size()]
					go(u, apart(u, g.door(b) + Vector2(randf_range(-0.7, 0.7), randf_range(-0.3, 0.7))))
		"look_go", "look":
			crowd.step(u, dt)
		"mk_go", "mk_at", "mk_home":   # at market, there or back
			g.selling.step(u, dt)
		"stroll":
			u.anim = "walk"
			if u.mate == null and u.serial % 4 == Engine.get_process_frames() % 4 and crowd.near(u) != null and crowd.call_over(u):
				return
			if step(u, dt):
				var m := u.mate
				if m != null and folk.has(m) and _at_leisure(m) and m.pos.distance_to(u.pos) < 1.3 and m.state in ["idle", "rest", "chat"]:
					u.state = "chat"
					u.timer = randf_range(5.0, 9.0)
					u.t0 = u.at
					m.state = "chat"
					m.mate = u
					m.timer = u.timer
					m.t0 = m.at - 0.4
				else:
					u.mate = null
					u.state = "idle"
					u.timer = randf_range(2.0, 6.0)
		"chat":
			var m := u.mate
			u.anim = "greet" if u.at - u.t0 < 2.6 else (said(mini(u.serial, m.serial) if m != null else 0, 0 if m == null or u.serial < m.serial else 1) if u.timer > 1.6 else "wave")
			if m == null or not folk.has(m) or m.state != "chat" or u.timer <= 0.0:
				u.mate = null
				u.state = "idle"
				u.timer = randf_range(1.0, 4.0)
			else:
				_face(u, m.pos - u.pos, dt)
		"gaze_go":   # down to the bank, to look at the lights on the water
			u.anim = "walk"
			if g.sky.raining:
				u.state = "idle"
				u.timer = 0.0
			elif step(u, dt):
				# Turn on the bank before sitting, even when arriving from the side.
				u.anim = "idle"
				var way = g.glim.water_from(u.pos)
				if way == Vector2.ZERO:
					u.state = "idle"
					u.timer = 0.0
				else:
					_face(u, way, dt)
					if absf(angle_difference(u.node.rotation.y, atan2(way.x, way.y))) < 0.2:
						u.state = "gaze"
						u.timer = randf_range(GAZE_STAY[0], GAZE_STAY[1])
		"gaze":
			u.anim = "sit" if (u.serial + u.variant) % 3 != 0 else "idle"   # most sit down; a few stand
			_face(u, g.glim.water_from(u.pos), dt)
			if u.timer <= 0.0 or g.sky.raining:
				u.state = "idle"
				u.timer = randf_range(0.5, 2.0)
		"rest":
			u.anim = "sit"
			if u.serial % 8 == Engine.get_process_frames() % 8 and crowd.near(u) != null and crowd.call_over(u):
				return
			if u.timer <= 0.0:
				u.state = "idle"
				u.timer = randf_range(0.5, 2.0)
		_:
			u.state = "idle"
			u.timer = randf_range(0.0, 2.0)

## Off to a place on the bank where the lamps shine on the water, if there is one near. Two may sit side by side.
func _to_water(u: Unit) -> bool:
	var s: Array = g.glim.spot_near(u.pos, GAZE_FAR)
	if s.is_empty():
		return false
	var beside := 0
	for m in folk:
		if m != u and (m.state == "gaze" or m.state == "gaze_go") and (m.path[m.path.size() - 1] if m.state == "gaze_go" and not m.path.is_empty() else m.pos).distance_to(s[0]) < 0.9:
			beside += 1
	if beside >= 2:
		return false
	var side := Vector2(-(s[1] as Vector2).y, (s[1] as Vector2).x)
	u.mate = null
	u.state = "gaze_go"
	go(u, (s[0] as Vector2) + side * (0.0 if beside == 0 else 0.34), true)
	return true

func _chat_mate(u: Unit) -> Unit:
	var best: Unit = null
	var bd := 7.0
	for m in folk:
		if m != u and _at_leisure(m) and (m.state == "idle" or m.state == "rest") and m.node.visible:
			var d := m.pos.distance_to(u.pos)
			if d < bd:
				bd = d
				best = m
	return best

## A little "z z" now and then over the houses where people are asleep.
func _zz(dt: float, night: bool) -> void:
	if not night:
		return
	_zz_t -= dt
	if _zz_t > 0.0:
		return
	_zz_t = randf_range(1.4, 2.8)
	var asleep: Array[Unit] = []
	for u in folk:
		if u.state == "sleep":
			asleep.append(u)
	if asleep.is_empty():
		return
	var u: Unit = asleep[randi() % asleep.size()]
	var p := u.home.center() + Vector3(randf_range(-0.4, 0.4), 1.5, 0.3) if u.home != null else Vector3(u.pos.x, 0.7, u.pos.y)
	g.floater.emit(p, "z z", "zz")

## Trees have grown back on these tiles: nobody may be left standing inside them.
func unstick(tiles: Array[Vector2i]) -> void:
	for l: Array in [folk, heroes, guards]:
		for u: Unit in l:
			var t := _tile(u.pos)
			if not tiles.has(t) or not g.grid.is_point_solid(t):
				continue
			var best := t
			var bd := 999.0
			for dj in range(-4, 5):
				for di in range(-4, 5):
					var n := t + Vector2i(di, dj)
					if n.x < 0 or n.y < 0 or n.x >= Terrain.N or n.y >= Terrain.N or g.grid.is_point_solid(n):
						continue
					var d := Vector2(di, dj).length()
					if d < bd:
						bd = d
						best = n
			u.pos = Vector2(best.x + 0.5, best.y + 0.5)
			u.path = PackedVector2Array()
			u.pi = 0

# ---------- hunting ----------

func _pick_prey(u: Unit) -> Unit:
	var best: Unit = null
	var bd := 999.0
	for a in beasts:
		if a.dead and a.foe != null and a.foe != u:
			continue
		var d := a.pos.distance_to(u.pos) - (30.0 if a.marked else 0.0) + a.hunters * 6.0
		if d < bd:
			bd = d
			best = a
	return best

func _hunter(u: Unit, dt: float, lodge: Game.Bld) -> void:
	u.cd -= dt
	match u.state:
		"hunt":
			var a := u.foe
			if a == null or not is_instance_valid(a.node) or not beasts.has(a):
				u.foe = null
				u.state = "idle"
				u.timer = 1.0
				return
			if a.dead:
				u.state = "fetch"
				a.foe = u
				go(u, a.pos + (u.pos - a.pos).normalized() * 0.34)
				return
			var dist := a.pos.distance_to(u.pos)
			if dist < 2.6:
				u.anim = "idle"   # (the throw itself is played by Fight, and the spear leaves the hand when it says so)
				_face(u, a.pos - u.pos, dt)
				if u.cd <= 0.0 and Fight.ready(u):
					var dmg := (9.0 + 3.0 * lodge.lvl) * (1.5 if a.marked else 1.0) * (1.6 if u.role == "hero" else 1.0)
					Fight.begin(self, u, a, dmg, 1.5, "throw")
			else:
				u.anim = "run"
				u.repath -= dt
				if u.repath <= 0.0 or u.pi >= u.path.size():
					u.repath = 0.9
					go(u, a.pos)
				u.speed = 2.3
				step(u, dt)
		"fetch":
			u.anim = "run" if u.loot >= 0.0 and u.foe != null and u.foe.cuts == g.cuts(u.foe.kind) else "walk"   # (back for the rest at a walk)
			u.speed = 2.3 if u.anim == "run" else 1.5
			if step(u, dt):
				var a := u.foe
				if a == null or not beasts.has(a):
					u.foe = null
					u.state = "idle"
					u.timer = 1.0
					return
				u.state = "butcher"   # down beside it with the parang: one load is cut and tied at a time
				u.timer = D.BUTCHER_SECS
				a.foe = u             # (it is this hunter's now, and waits while it is being cut up)
				a.timer = maxf(a.timer, 150.0)
		"butcher":
			var a := u.foe
			if a == null or not beasts.has(a):
				u.foe = null
				u.state = "idle"
				u.timer = 1.0
				return
			u.anim = "butcher"
			_face(u, a.pos - u.pos, dt)
			if u.timer <= 0.0:
				# the whole kill is worth what it always was; it comes home in as many loads as the beast has
				var n := g.cuts(a.kind)
				if a.cuts == n:
					g.stats["hunts"] = int(g.stats["hunts"]) + 1   # (counted with the first load cut, as when a kill was carried off whole)
				u.loot = (14.0 if a.kind == "rusa" else 5.0) * (D.KILL_MEAT if g.run == null else 1.0) / n * D.per_worker("pemburu", lodge.lvl) * (1.0 + g.hero_bonus("jaafar")) * g.bonus(lodge)
				a.cuts -= 1
				a.timer = 150.0   # (what is left waits for the hunter)
				if a.cuts <= 0:
					beasts.erase(a)
					a.node.queue_free()
					u.foe = null
				else:
					var left := float(a.cuts) / n
					a.node.scale = Vector3.ONE * (1.15 if a.kind == "rusa" else 1.0) * lerpf(0.62, 1.0, left)   # less of it each time
				u.state = "bring"
				u.speed = 1.3
				u.cargo = "daging"
				u.pack = Cargo.pack("venison" if a.kind == "rusa" else "fowl", Cargo.way("venison", u.fem, u.serial), clampi(n - 1 - a.cuts, 0, 2) if a.kind == "rusa" else 1)   # carry: the kill on the spear, the best cuts last
				u.bear = Cargo.bear(u.pack)
				u.src = lodge
				u.dst = lodge if g.piles.goes_home(lodge, "daging", u.loot) else null   # (home onto the lodge's rack when the stores have plenty)
				go(u, apart(u, g.door(u.dst if u.dst != null else g.drop_for(u.pos, "daging"))))   # the meat goes to the palace or the nearest granary
		"bring":
			u.anim = u.bear
			if step(u, dt):
				if u.loot > 0.0 and u.dst == lodge and g.blds.has(lodge):
					g.dropoff(lodge, lodge, "daging", u.loot, Vector3(u.pos.x, 1.0, u.pos.y))
				elif u.loot > 0.0:
					g.deliver(lodge, "daging", u.loot, Vector3(u.pos.x, 1.0, u.pos.y))
				u.loot = 0.0
				u.dst = null
				u.cargo = ""
				if u.foe != null and beasts.has(u.foe) and u.foe.dead:   # back for the next load
					u.state = "fetch"
					go(u, u.foe.pos + (u.pos - u.foe.pos).normalized() * 0.34)
					return
				u.foe = null
				u.state = "idle"
				u.pause = 0.6
				u.anim = "set_down"   # carry: the last of it is set down, not dropped out of the picture
				u.timer = randf_range(2.0, 5.0)
		"idle", "wait", "lodge":
			if u.state == "lodge":
				_play(u, lodge, dt)
			else:
				u.anim = "idle" if u.pause <= 0.0 else "set_down"
				u.pause -= dt
			if u.timer <= 0.0:
				if u.role == "villager" and _from_pile(u, lodge):   # (the hunters' hero hunts, and leaves the carrying in to the others)
					return
				var a := _pick_prey(u)
				u.timer = 2.5
				if a != null:
					u.beat = null
					u.walking = false
					u.foe = a
					a.hunters += 1
					u.state = "hunt"
					u.repath = 0.0
				elif u.state != "lodge":
					u.state = "to_lodge"
					go(u, apart(u, g.door(lodge) + Vector2(randf_range(-0.6, 0.6), randf_range(0, 0.6))))
		_:
			u.anim = "walk"
			u.speed = 1.3
			if step(u, dt):
				if u.role == "villager":   # nothing to hunt: tools to mend and meat to smoke
					u.state = "lodge"
					_routine(u, lodge, "")
				else:
					u.state = "idle"
				u.timer = randf_range(2.0, 4.0)

func _shoot(from: Vector2, target: Unit, dmg: float, by: Unit) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = _shot_mesh
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	shots.append({"node": mi, "from": Vector3(from.x, 0.45, from.y), "to": target, "t": 0.0, "dmg": dmg, "by": by, "dur": maxf(0.25, from.distance_to(target.pos) / 9.0)})

func _shots(dt: float) -> void:
	for s: Dictionary in shots.duplicate():
		var tgt: Unit = s["to"]
		if not is_instance_valid(tgt.node):
			(s["node"] as Node3D).queue_free()
			shots.erase(s)
			continue
		s["t"] = float(s["t"]) + dt / float(s["dur"])
		var t: float = s["t"]
		var a: Vector3 = s["from"]
		var b := Vector3(tgt.pos.x, 0.3, tgt.pos.y)
		var p := a.lerp(b, minf(t, 1.0))
		p.y += sin(minf(t, 1.0) * PI) * 0.6
		var n: Node3D = s["node"]
		var prev := n.position
		n.position = p
		if (p - prev).length() > 0.001:
			n.look_at(p + (p - prev), Vector3.UP)
			n.rotate_object_local(Vector3.UP, PI)
		if t >= 1.0:
			shots.erase(s)
			var way := Vector2(b.x - a.x, b.z - a.z).normalized()
			if tgt.dead:
				n.queue_free()
				continue
			Fight.impact(self, tgt, way, false)
			# the spear stays in what it hit for a while
			n.reparent(tgt.node)
			n.position = Vector3(0, 0.2 if tgt.animal else 0.26, 0) / tgt.node.scale.y
			var gone := n.create_tween()   # (its own: it goes with the spear if the body is taken away first)
			gone.tween_interval(2.5)
			gone.tween_callback(n.queue_free)
			hurt(tgt, float(s["dmg"]), s["by"])

func hurt(u: Unit, dmg: float, by: Unit) -> void:
	if u.dead:
		return
	u.hp -= dmg
	g.floater.emit(Vector3(u.pos.x, 0.9, u.pos.y), "-%d" % int(dmg), "hit")
	if u.role == "beast":
		u.state = "flee"
		u.timer = 2.4
		u.speed = 2.7 * (0.55 + 0.45 * clampf(u.hp / maxf(u.hp_max, 1.0), 0.0, 1.0))   # the worse hurt, the slower it gets away
		var away := (u.pos - by.pos).normalized() if by != null else Vector2(0, -1)
		go(u, _jungle_near(u.pos + away * 3.0, 2))
	if u.hp <= 0.0:
		_die(u)

func _die(u: Unit) -> void:
	u.dead = true
	u.path = PackedVector2Array()
	match u.role:
		"beast":
			Fight.fall(self, u, false)
			u.timer = 45.0
			u.cuts = g.cuts(u.kind)
		"tiger":
			var gold := 40 + 20 * g.istana_lvl()
			g.add("emas", gold, Vector3(u.pos.x, 1.0, u.pos.y))
			g.stats["tigers"] = int(g.stats["tigers"]) + 1
			g.toast.emit(L.t("tiger_dead", [gold]), 2)
			foes.erase(u)
			Fight.fall(self, u, true)
			_all_clear()
		"lanun":
			raid["killed"] = int(raid.get("killed", 0)) + 1
			foes.erase(u)
			Fight.fall(self, u, true)
			_raid_check()
		"pendekar", "hero":
			# struck down, not killed: to a sick-bed for days (see _wounded)
			u.dead = false
			if g.armour.takes_blow(self, u):   # ... unless what they wear takes the blow
				return
			u.hp = u.hp_max * 0.1
			u.foe = null
			_wounded(u, true)

## A warrior (or a fighting hero) who has been struck down: off to an infirmary bed or the healer's couch if one is
## free, else to sit it out at the arena, which takes far longer. `first` = just now (the kampung is told).
func _wounded(u: Unit, first: bool) -> void:
	_leave_place(u)
	_set_lying(u, false)
	u.state = "recover"
	u.speed = D.WALK * 0.5
	u.lift = 0.0
	var b := _care(u)
	var t := D.WOUND_ALONE
	if b != null:
		t = D.WOUND_WARD if b.id == "hospital" else D.WOUND_TABIB
		_claim(u, b, _free_spot(b))
		go(u, g.door(b))
	elif u.work != null:
		go(u, g.door(u.work))
	t *= 1.0 - g.study("physic")
	u.timer = t if first else minf(u.timer, t)
	if first:
		var days := "%.1f" % (t / DaySky.DAY_LEN)
		g.toast.emit(L.t("wounded_ward", [L.t("b_" + b.id), days]) if b != null else L.t("wounded_alone", [days]), 1)

## How many warriors and heroes are laid up with wounds.
func wounded() -> int:
	var n := 0
	for u in guards:
		if u.state == "recover":
			n += 1
	for u in heroes:
		if u.state == "recover":
			n += 1
	return n

## ...and how many of them are warriors (the heroes apart).
func wounded_guards() -> int:
	var n := 0
	for u in guards:
		n += int(u.state == "recover")
	return n

## Days of mending: the walk to the bed, the bed, and up again when the time is served.
func _mend(u: Unit, dt: float) -> void:
	if u.visit != null and (not g.blds.has(u.visit) or _guest(u.visit, u.place) != u):
		_leave_place(u)
		_set_lying(u, false)
		_wounded(u, false)   # the bed is gone: another, or none
	if u.pi < u.path.size():
		u.anim = "walk_limp"
		u.speed = D.WALK * 0.5
		if step(u, dt) and u.visit != null:
			var s: Array = _spots(u.visit)[u.place]
			u.pos = _world(u.visit, s[0], s[1])
			u.lift = s[2]
			var d := _dir(u.visit, s[3])
			u.node.rotation.y = atan2(d.x, d.y)
			_set_lying(u, true)
			if g.dose(u.visit):
				u.timer *= D.SICK_UBAT
				g.floater.emit(Vector3(u.pos.x, 1.2, u.pos.y), "-1", "ubat")
	elif u.visit != null:
		u.anim = "lie_sick"
	else:
		u.anim = "sit"
		u.mend_t -= dt
		if u.mend_t <= 0.0:   # no bed yet: is one free by now?
			u.mend_t = 12.0
			if _care(u) != null:
				_wounded(u, false)
	if u.timer <= 0.0:
		var nursed := u.visit != null
		var out := g.door(u.visit) if nursed else u.pos
		_leave_place(u)
		_set_lying(u, false)
		u.lift = 0.0
		u.pos = out
		u.hp = u.hp_max
		u.state = "idle"
		u.speed = 1.3
		if nursed:
			g.stats["cured"] = int(g.stats["cured"]) + 1
		g.toast.emit(L.t("wounded_back"), 0)

func _vanish(u: Unit) -> void:
	var n := u.node
	var tw := create_tween()
	tw.tween_property(n, "scale", Vector3(0.01, 0.01, 0.01), 0.5)
	tw.tween_callback(n.queue_free)

func _all_clear() -> void:
	if foes.is_empty() and raid.is_empty():
		g.alert.emit(false)

# ---------- wild animals ----------

func _beasts(dt: float) -> void:
	_beast_t -= dt
	var lodges := g.count("pemburu")
	var want := 4 + 2 * lodges
	if _beast_t <= 0.0 and beasts.size() < mini(want, 12):
		_beast_t = 7.0
		var p := _jungle_near(Vector2(randf_range(2, Terrain.N - 2), randf_range(1, Terrain.SEA_Z - 1)), 3)
		if g.terrain.tile(int(p.x), int(p.y)) == Terrain.JUNGLE:
			var kind := "rusa" if randf() < 0.65 else "ayam"
			var u := _unit(kind, "beast", p, 0, true)
			u.hp = 30.0 if kind == "rusa" else 9.0
			u.hp_max = u.hp
			u.node.scale = Vector3.ONE * 1.15
			beasts.append(u)
	for u: Unit in beasts.duplicate():
		u.timer -= dt
		if u.dead:
			if u.foe != null and (not (folk.has(u.foe) or heroes.has(u.foe)) or u.foe.foe != u):
				u.foe = null   # the hunter who claimed it was called away: it is anybody's now
			if u.timer <= 0.0 and u.foe == null:
				beasts.erase(u)
				u.node.queue_free()
			continue
		match u.state:
			"flee":
				step(u, dt)
				if u.timer <= 0.0:
					u.state = "idle"
					u.speed = 0.8
					u.timer = randf_range(1.0, 3.0)
			"roam":
				if step(u, dt):
					u.state = "idle"
					u.timer = randf_range(2.0, 6.0)
			_:
				if u.timer <= 0.0:
					u.state = "roam"
					u.speed = 0.7
					go(u, _jungle_near(u.pos, 3))
		_animate(u, dt)

func mark(u: Unit) -> void:
	u.marked = true

# ---------- tiger and pirates ----------

func spawn_tiger() -> void:
	var p := g.terrain.wild_edge(Terrain.N * 0.375, Terrain.N * 0.875, 4.5)
	var u := _unit("harimau", "tiger", p, 0, true)
	u.hp = 70.0 + 30.0 * g.istana_lvl()
	u.hp_max = u.hp
	u.atk = 8.0 + 2.0 * g.istana_lvl()
	u.speed = 1.5
	u.origin = p
	u.node.scale = Vector3.ONE * 1.25
	var cands: Array[Game.Bld] = []
	for b in g.blds:
		if b.id in ["kandang", "gudang", "sawah", "rumah"]:
			cands.append(b)
	u.target_b = cands[randi() % cands.size()] if not cands.is_empty() else g.find("istana")
	u.prey = randf() < Hayat.PREY
	u.state = "advance"
	go(u, g.door(u.target_b))
	foes.append(u)

## Who comes raiding: pirates in their perahu, or now and then a landing party from a ship of Portugal, Holland
## or Britain. The soldiers are no stronger than pirates, man for man, but two in three carry muskets (see _foes).
const RAIDERS := ["lanun", "lanun", "lanun", "portugis", "belanda", "inggeris"]

func spawn_raid(n: int, who := "") -> void:
	if who == "":   # (a short run is measured against pirates)
		who = "lanun" if g.run != null else RAIDERS[randi() % RAIDERS.size()]
	var x := randf_range(Terrain.N * 0.44, Terrain.N * 0.84)
	var land := Vector2(x, Terrain.SEA_Z - 0.7)
	raid = {"n": n, "killed": 0, "stolen": 0, "gone": 0, "t": 0.0, "land": land, "spawned": false, "who": who, "fired": false}
	raid_boat = MeshInstance3D.new()
	(raid_boat as MeshInstance3D).mesh = Models.mesh("lanun" if who == "lanun" else "kapal_" + who) if not L.inland() else ModelsBoats.lighter(0)   # (no sea: no ship of war either)
	raid_boat.position = Vector3(x + 5.0, -0.1, Terrain.SEA_Z + 3.5)
	raid_boat.rotation.y = -PI * 0.5 - 0.5
	add_child(raid_boat)

func _raid_check() -> void:
	if raid.is_empty() or not raid["spawned"]:
		return
	for f in foes:
		if f.role == "lanun":
			return
	var stolen := int(raid["stolen"])
	if stolen == 0 or int(raid["killed"]) * 2 >= int(raid["n"]):
		var gold := 50 * g.istana_lvl() + stolen
		g.add("emas", gold)
		g.stats["raids"] = int(g.stats["raids"]) + 1
		g.toast.emit(L.t("raid_won", [L.t("foe_" + str(raid.get("who", "lanun"))), gold]), 2)
	else:
		g.toast.emit(L.t("raid_lost", [L.t("foe_" + str(raid.get("who", "lanun"))), stolen]), 1)
	raid = {}
	if raid_boat:
		var rb := raid_boat
		raid_boat = null
		var tw := create_tween()
		tw.tween_property(rb, "position", rb.position + Vector3(6, 0, 4), 6.0)
		tw.tween_callback(rb.queue_free)
	g.changed.emit()
	_all_clear()

func _defenders() -> Array[Unit]:
	var out: Array[Unit] = []
	for u in guards:
		if u.state != "recover":
			out.append(u)
	for u in heroes:
		if u.hero in ["awang", "laksamana"] and u.state != "recover":
			out.append(u)
	return out

func _foes(dt: float) -> void:
	# raid boat lands, pirates jump out
	if not raid.is_empty() and not raid["spawned"]:
		raid["t"] = float(raid["t"]) + dt
		var land: Vector2 = raid["land"]
		var dst := Vector3(land.x, -0.1, Terrain.SEA_Z + 0.9)
		raid_boat.position = raid_boat.position.lerp(dst, minf(1.0, dt * 0.6))
		var who: String = raid.get("who", "lanun")
		if who != "lanun" and not raid["fired"] and float(raid["t"]) > 4.6:
			# a ship of the line announces itself: one gun over the kampung's heads, and the ball throws up the sand
			raid["fired"] = true
			var from := raid_boat.position + Vector3(0, 0.55, -0.5)
			Fx.gunsmoke(self, from, Vector3(-0.2, 0.25, -1.0), 4.0 if not L.inland() else 1.2)   # (out of a boat: a musket)
			g.sound.emit("bamboo_cannon", from)
			var hit := land + Vector2(randf_range(-2.5, 2.5), randf_range(-2.6, -1.2))
			Fx.dust(self, Vector3(hit.x, ground_y(hit) + 0.05, hit.y), 14)
		if float(raid["t"]) > 7.0:
			raid["spawned"] = true
			var targets: Array[Game.Bld] = []
			for b in g.blds:
				if b.id in ["gudang", "istana", "kedai", "pelabuhan"]:
					targets.append(b)
			for k in int(raid["n"]):
				var u := _unit(who, "lanun", land + Vector2(randf_range(-0.8, 0.8), randf_range(-0.3, 0.3)), k % 3)
				u.gun = who != "lanun" and k % 3 != 2   # (the third of each three is the officer, with his sabre)
				u.hp = 34.0 + 8.0 * g.istana_lvl()
				u.hp_max = u.hp
				u.atk = 4.0 + g.istana_lvl()
				u.speed = 1.4
				u.origin = land
				u.target_b = targets[randi() % targets.size()]
				u.prey = k == 0 and randf() < Hayat.PREY
				u.state = "advance"
				go(u, g.door(u.target_b) + Vector2(randf_range(-0.4, 0.4), randf_range(-0.2, 0.4)))
				foes.append(u)
	var defs := _defenders()
	for u: Unit in foes.duplicate():
		if u.dead:   # (struck down a moment ago, in this same frame)
			continue
		u.cd -= dt
		u.timer -= dt
		# fight whoever is on top of us
		var near: Unit = null
		var nd := 3.9 if u.gun else 0.85
		for d in defs:
			var dist := d.pos.distance_to(u.pos)
			if dist < nd:
				nd = dist
				near = d
		if near != null and u.state != "leave":
			u.anim = "guard"
			_face(u, near.pos + (near.berth if g.run == null else Vector2.ZERO) - u.pos, dt)
			if u.gun and (nd > 0.85 or (u.cd <= 0.0 and Fight.ready(u) and randf() < 0.5)):
				# a musket: one shot is three blows' worth, and takes three blows' time to load again; with
				# somebody upon them it is fired point-blank as often as it is swung by the barrel
				if not u.aimed:
					u.aimed = true
					u.cd = maxf(u.cd, randf_range(0.3, 0.9))   # (halt, and up with the piece)
				if u.cd <= 0.0 and Fight.ready(u):
					Fight.begin(self, u, near, u.atk * 3.0 * randf_range(0.8, 1.2) / (1.0 - Fight.GUN_MISS) * 0.8, 3.0, "shoot")
			elif u.cd <= 0.0 and Fight.ready(u):
				Fight.begin(self, u, near, u.atk * randf_range(0.8, 1.2), 1.0)
		else:
			if u.prey and u.state != "leave" and u.cd <= 0.0:   # nobody to stop them, and somebody in their way
				var v := _victim(u, defs)
				if v != null:
					u.prey = false
					u.cd = 1.5
					_face(u, v.pos - u.pos, dt)
					g.hayat.doom(v, "tiger" if u.role == "tiger" else "raid")
			match u.state:
				"advance":
					u.anim = "run" if u.role == "lanun" else "walk"
					if step(u, dt):
						u.state = "loot"
						u.timer = 6.0 if u.role == "tiger" else 4.0
				"loot":
					u.anim = "work"
					if u.timer <= 0.0:
						if u.role == "tiger":
							var took := 0.0
							for r: String in ["daging", "padi", "ikan"]:
								var t := minf(float(g.res[r]), 30.0 - took)
								g.res[r] = float(g.res[r]) - t
								took += t
							g.toast.emit(L.t("tiger_stole", [int(took)]), 1)
						else:
							var t := minf(float(g.res["emas"]), 20.0 + 10.0 * g.istana_lvl())
							g.res["emas"] = float(g.res["emas"]) - t
							u.loot = t
							raid["stolen"] = int(raid["stolen"]) + int(t)
						g.changed.emit()
						u.state = "leave"
						u.speed *= 1.25
						go(u, u.origin)
				"leave":
					u.anim = "run"
					if step(u, dt):
						foes.erase(u)
						u.node.queue_free()
						if u.role == "lanun":
							raid["gone"] = int(raid["gone"]) + 1
							_raid_check()
						else:
							_all_clear()
						continue
		_animate(u, dt)

## Whom a tiger or a raider out for blood falls upon: somebody out of doors within reach, with no warrior near.
func _victim(f: Unit, defs: Array[Unit]) -> Unit:
	if g.pop <= D.MIN_POP or not g.hayat.may_take():
		return null
	for l: Array[Unit] in [folk, kin]:
		for v: Unit in l:
			if v.gone or not v.node.visible or v.director != null or v.pos.distance_squared_to(f.pos) > 0.81:
				continue
			var safe := false
			for d in defs:
				if d.pos.distance_squared_to(v.pos) < 6.25:
					safe = true
			if not safe:
				return v
	return null

func _guard(u: Unit, dt: float) -> void:
	if g.armour.leads(self, u, dt):   # being fitted at the Armourer's Shed
		return
	_fighter(u, dt, "silat")

func _fighter(u: Unit, dt: float, rest_anim: String) -> bool:
	u.cd -= dt
	u.timer -= dt
	if u.gr > 0.0 and foes.is_empty():
		_greeting(u, dt)
		return true
	if u.state == "recover":
		_mend(u, dt)
		return true
	if not foes.is_empty():
		if u.foe == null or not foes.has(u.foe):
			var best: Unit = null
			var bd := 999.0
			for f in foes:
				var d := f.pos.distance_to(u.pos) - (50.0 if f.marked else 0.0)
				if d < bd:
					bd = d
					best = f
			u.foe = best
			u.repath = 0.0
		var f := u.foe
		var dist := f.pos.distance_to(u.pos)
		if dist < 0.7:
			u.anim = "guard"
			_face(u, f.pos - u.pos - (u.berth if g.run == null else Vector2.ZERO), dt)
			if u.cd <= 0.0 and Fight.ready(u):
				Fight.begin(self, u, f, u.atk * randf_range(0.8, 1.25) * (1.5 if rally_t > 0.0 else 1.0), 0.8)
		else:
			u.anim = "run"
			u.repath -= dt
			if u.repath <= 0.0 or u.pi >= u.path.size():
				u.repath = 0.6
				go(u, f.pos)
			step(u, dt)
		u.state = "fight"
		u.clocked = false
		return true
	if u.state == "fight":
		u.state = "back"
		u.foe = null
		u.anim = "cheer"
		u.timer = 2.0
		return true
	if u.state == "back":
		if u.timer <= 0.0:
			u.state = "return"
			if u.work != null:
				go(u, g.door(u.work))
		return true
	u.hp = minf(u.hp_max, u.hp + dt * 2.0)
	if u.role != "pendekar":
		return false
	# drill inside the arena
	match u.state:
		"return", "walk":
			u.anim = "walk"
			u.speed = 1.3
			if step(u, dt):
				u.state = "drill" if u.state == "walk" else "idle"   # stand: not in the doorway
				u.timer = randf_range(12.0, 24.0)
				u.speed = 2.3
		"watch":   # two of them keep the palace door
			u.anim = "walk" if u.pi < u.path.size() else ["idle", "look_up", "idle", "listen"][int(u.at / 6.0) % 4]
			u.speed = 1.1
			if u.pi < u.path.size():
				step(u, dt)
			else:
				_face(u, Vector2(0.2, 1.0), dt)
			if u.timer <= 0.0:
				u.state = "idle"
		"drill":
			# the day's training: the forms, punches from the horse stance, the forms again, kicks, and in between
			# those who stand near enough to one another spar. All in time with one another.
			u.clocked = true
			var slot := int(clock / 13.0) % 6
			var mate := _spar_mate(u) if slot % 3 == 2 else null
			if mate != null:
				var first := guards.find(u) < guards.find(mate)
				u.anim = "spar_a" if first else "spar_b"
				_face(u, mate.pos - u.pos, dt)
				if first and u.near:   # blade on blade
					var c := fposmod(clock, AnimsVariety.SPAR * 0.5)
					if c >= 0.5 and c - dt < 0.5:
						g.sound.emit("clang", Vector3(u.pos.x, 0.4, u.pos.y))
			else:
				u.anim = rest_anim if rest_anim != "silat" else ["silat", "drill_punch", "silat", "silat", "drill_kick", "silat"][slot]
				_face(u, Vector2(0.6, 0.8), dt)
			if u.work != null and u.work.mesh != null:   # stand: on the boards, once it is known where they are
				var gr := Solid.of(u.work)
				var l := _local(u.work, u.pos)
				if gr.ready and not Solid.roomy(gr, Vector2i(floori(l.x / Solid.CELL), floori(l.y / Solid.CELL)), -1.0):
					u.timer = 0.0
			if u.timer <= 0.0:
				u.state = "idle"
		_:
			u.clocked = false
			var post := guards.find(u)
			var ist := g.find("istana") if guards.size() >= 3 and post < 2 else null
			if ist != null:
				u.state = "watch"
				u.timer = randf_range(50.0, 70.0)
				go(u, g.door(ist) + Vector2(-0.45 if post == 0 else 0.45, 0.0))
			elif u.work != null:
				u.state = "walk"
				var at := _rand_in(u.work, 0.8)   # stand: clear of the racks and the drums
				go(u, g.door(u.work))
				u.path.append_array(indoors(u.work, u.path[u.path.size() - 1], at))
	return true

## Whom a warrior at drill spars with: the nearest other one at drill, if each is the other's nearest and they
## stand at a sword's length.
func _spar_mate(u: Unit) -> Unit:
	var m := _drill_near(u)
	if m == null or _drill_near(m) != u:
		return null
	var d := m.pos.distance_to(u.pos)
	return m if d > 0.3 and d < 0.85 else null

func _drill_near(u: Unit) -> Unit:
	var best: Unit = null
	var bd := 1e9
	for o in guards:
		if o != u and o.state == "drill" and o.work == u.work:
			var d := o.pos.distance_squared_to(u.pos)
			if d < bd:
				bd = d
				best = o
	return best

static var NIGHT_LOSES := "--night-loses" in OS.get_cmdline_user_args()   # checks: the old loss, to show the stock check sees it

func _hero(u: Unit, dt: float, night: bool) -> void:
	u.node.visible = true
	if u.hero in ["awang", "laksamana"]:
		if _fighter(u, dt, "silat"):
			return
	# A kill is brought in before bed, as the hunters do: a load in hand at nightfall was lost (the hero lay down with
	# it, and the next morning's kill took its place).
	if u.hero == "jaafar" and u.loot > 0.0 and not NIGHT_LOSES:
		if u.work != null and u.work.id == "pemburu" and g.blds.has(u.work) and u.state == "bring":
			_hunter(u, dt, u.work)
			return
		_drop_load(u)   # (no lodge any more, or called away: what is in hand goes to the stores)
	u.timer -= dt
	# Night: heroes keep no house. From bedtime to first light each lies down on a mat on open ground near where the
	# evening found them (the owner: "they sleep on the ground"); the two fighters are up at once when raiders come,
	# because _fighter above answers before this.
	var t: float = g.sky.t
	if t >= D.SLEEP_AT and t < D.WAKE_AT:
		match u.state:
			"bed":
				u.anim = "sleep"
			"bed_go":
				u.anim = "walk"
				u.speed = 1.0
				if step(u, dt):
					u.state = "bed"
					u.node.rotation.y = randf_range(-0.6, 0.6) + PI * 0.75   # lying across the view, head up the slope of the screen
			_:
				u.state = "bed_go"
				go(u, _bed_spot(u))
		return
	if u.state == "bed" or u.state == "bed_go":
		u.state = "idle"
	if u.hero == "jaafar" and u.work != null and u.work.id == "pemburu" and not night:
		_hunter(u, dt, u.work)
		return
	match u.state:
		"move":
			u.anim = "walk"
			u.speed = 1.2
			if step(u, dt):
				u.state = "stay"
				u.timer = randf_range(5.0, 10.0)
		"stay":
			u.anim = "silat" if u.hero in ["awang", "laksamana"] else ("work" if u.hero == "timah" else "idle")
			if u.timer <= 0.0:
				u.state = "idle"
		_:
			var b := u.work if (u.work != null and randf() < 0.75) else g.blds[randi() % g.blds.size()]
			u.state = "move"
			var spot := g.door(b) + Vector2(randf_range(-0.6, 0.6), randf_range(0.0, 0.6))
			if b.id == "sawah" and not Solid.of(b).ready:   # stand: its huts are not known yet
				go(u, apart(u, spot))
			elif b.id == "sawah":
				go(u, g.door(b))
				u.path.append_array(indoors(b, u.path[u.path.size() - 1], _rand_in(b, 0.5)))   # stand
			else:
				go(u, apart(u, spot))

## Open ground for a hero's mat: the nearest tile to where they stand that is free, not a road and not at a door,
## and that no other hero has taken.
func _bed_spot(u: Unit) -> Vector2:
	var c := _tile(u.pos)
	var best := u.pos
	var best_d := 1.0e9
	for dj in range(-4, 5):
		for di in range(-4, 5):
			var q := Vector2i(c.x + di, c.y + dj)
			if q.x < 1 or q.y < 1 or q.x >= Terrain.N - 1 or q.y >= Terrain.N - 1:
				continue
			if g.grid.is_point_solid(q) or not g.terrain.walkable(q.x, q.y) or g.road_at(q) != null:
				continue
			var at := Vector2(q.x + 0.5, q.y + 0.5)
			var bad := false
			for b in g.blds:
				if g.door(b).distance_squared_to(at) < 1.2:
					bad = true
					break
			for h in heroes:
				if h != u and (h.state == "bed" or h.state == "bed_go") and (h.pos if h.state == "bed" else (h.path[h.path.size() - 1] if h.path.size() > 0 else h.pos)).distance_squared_to(at) < 1.0:
					bad = true
					break
			if bad:
				continue
			var d := at.distance_squared_to(u.pos) + randf() * 0.5
			if d < best_d:
				best_d = d
				best = at
	return best

func _towers(dt: float) -> void:
	if foes.is_empty():
		return
	for b in g.blds:
		if b.id != "menara" or b.workers <= 0 or not g.on_shift(b):   # arrows need a guard on the tower
			continue
		b.cd -= dt
		if b.cd > 0.0:
			continue
		var c := Vector2(b.i + 0.5, b.j + 0.5)
		for f in foes:
			if f.pos.distance_to(c) < 4.5 + b.lvl:
				b.cd = 1.4
				_shoot(c, f, (5.0 + 4.0 * b.lvl) * (1.0 + g.study("arms")), null)
				(shots[shots.size() - 1] as Dictionary)["from"] = Vector3(c.x, 1.6, c.y)
				break

## First light: tigers slink back to the jungle and raiders run for their boat. True if anybody was still here.
func dawn() -> bool:
	var any := false
	if not raid.is_empty() and not raid["spawned"]:   # still at sea: they turn back
		raid = {}
		if raid_boat != null:
			raid_boat.queue_free()
			raid_boat = null
		any = true
	for u in foes:
		if u.dead or u.state == "leave" or not (u.role == "tiger" or u.role == "lanun"):
			continue
		u.state = "leave"
		u.speed *= 1.25
		u.foe = null
		go(u, u.origin)
		any = true
	return any

func rally(f: Unit) -> bool:
	if _defenders().is_empty():
		return false
	for x in foes:
		x.marked = false
	f.marked = true
	rally_t = 8.0
	for d in _defenders():
		d.foe = null
	return true

# ---------- the white mousedeer ----------

func spawn_kancil() -> void:
	if kancil:
		return
	var p := g.terrain.wild_edge(Terrain.N * 0.34, Terrain.N * 0.875, 5.2)
	kancil = _unit("kancil", "kancil", p, 0, true)
	kancil.node.scale = Vector3.ONE * 1.6
	kancil.timer = 40.0
	kancil.speed = 1.6

func _kancil(dt: float) -> void:
	var u := kancil
	u.timer -= dt
	if u.timer <= 0.0:
		u.node.queue_free()
		kancil = null
		return
	if step(u, dt):
		if randf() < dt * 0.8:
			go(u, u.pos + Vector2(randf_range(-2.5, 2.5), randf_range(-0.6, 2.2)))
	_animate(u, dt)
	u.node.position.y += absf(sin(u.at * 7.0)) * 0.08 if u.pi < u.path.size() else 0.0

func catch_kancil() -> void:
	var u := kancil
	var ist := g.istana_lvl()
	var p := Vector3(u.pos.x, 0.8, u.pos.y)
	var r: String = ["padi", "kayu", "emas"][randi() % 3]
	g.add(r, (60.0 if r != "emas" else 35.0) * ist, p)
	g.add("emas", 15.0 * ist, p + Vector3(0.4, 0.3, 0))
	g.gathered.emit(p, {r: 3, "emas": 3}, u.node)
	g.toast.emit(L.t("kancil_got"), 2)
	g.stats["kancil"] = int(g.stats.get("kancil", 0)) + 1
	g.changed.emit()
	_vanish(u)
	kancil = null

# ---------- trading ships ----------

func ship_arrive(kind: String, pel: Game.Bld) -> void:
	_clear_crew()
	if ship_node:
		ship_node.queue_free()
	ship_node = MeshInstance3D.new()
	(ship_node as MeshInstance3D).mesh = Models.mesh(kind) if not L.inland() else ModelsBoats.lighter(1)   # (a broad river boat: no junk sails up into the hills)
	var corner := _world(pel, 0, 0)
	_pier = Transform3D(Basis(Vector3.UP, pel.rot), Vector3(corner.x, 0, corner.y))
	ship_to = Vector3(pel.i + 1.5, -0.12, pel.j + 5.6)
	ship_from = Vector3(minf(ship_to.x + 9.0, Terrain.N - 2.0), -0.12, Terrain.SEA_Z + 3.6)
	if Lighters.room(g, pel):
		ship_to = Vector3(pel.i + Lighters.WEST, -0.12, pel.j + Lighters.AWAY)
		ship_from = Vector3(minf(ship_to.x + 9.0, Terrain.N - 2.0), -0.12, ship_to.z)
	ship_node.position = ship_from
	ship_node.rotation.y = -PI * 0.5
	ship_node.scale = Vector3(0.3, 0.3, 0.3)
	add_child(ship_node)
	ship_state = "in"
	ship_t = 0.0
	if Lighters.room(g, pel):
		_lighters = Lighters.new()
		add_child(_lighters)
		_lighters.setup(self, kind, pel)

func _clear_crew() -> void:
	if _crew:
		_crew.queue_free()
		_crew = null
	if _lighters:
		_lighters.queue_free()
		_lighters = null

func ship_leave() -> void:
	if _lighters:
		_lighters.leave()   # (they row off before her, and are gone when the last goods are off the pier)
	else:
		_clear_crew()
	if ship_node:
		ship_t = clampf(9.0 - ship_t, 0.0, 9.0) if ship_state == "in" else 0.0   # (on her way in still: she turns round where she is)
		ship_state = "out"

func _ship(dt: float) -> void:
	if _lighters:
		_lighters.tick(dt)
		if _lighters.done():
			_clear_crew()
	if ship_node == null:
		return
	ship_t += dt
	var bob := sin(ship_t * 1.3) * 0.02
	match ship_state:
		"in":
			var t := smoothstep(0.0, 1.0, minf(1.0, ship_t / 9.0))
			ship_node.position = ship_from.lerp(ship_to, t) + Vector3(0, bob, 0)
			ship_node.scale = Vector3.ONE * lerpf(0.3, 1.0, minf(1.0, ship_t / 2.5))
			if _lighters:
				ship_node.rotation.y = Lighters.heading("in", ship_t)
			if ship_t >= 9.0:
				ship_state = "docked"
				if not HEADLESS and _lighters == null:
					_crew = DockCrew.new()
					add_child(_crew)
					_crew.transform = _pier
					_crew.setup()
		"docked":
			if _crew and _crew.in_view.is_on_screen():
				var zoom := rig.zoom if rig != null else 0.0
				_crew.advance(ship_t - 9.0, 2 if zoom > 24.0 else (1 if zoom > 13.0 else 0))
			ship_node.position.y = ship_to.y + bob
			ship_node.rotation.z = sin(ship_t * 0.9) * 0.02
		"out":
			var t := smoothstep(0.0, 1.0, minf(1.0, ship_t / 9.0))
			ship_node.position = ship_to.lerp(ship_from, t) + Vector3(0, bob, 0)
			if _lighters:
				ship_node.rotation.y = rotate_toward(ship_node.rotation.y, Lighters.heading("out", ship_t), dt * 1.2)
			ship_node.scale = Vector3.ONE * lerpf(1.0, 0.3, clampf((ship_t - 6.5) / 2.5, 0.0, 1.0))
			if ship_t >= 9.0:
				ship_node.queue_free()
				ship_node = null
				ship_state = ""

## Nearest tappable creature to a screen point (for input). Returns [type, unit] or [].
func pick(sp: Vector2, rig: CamRig, radius := 46.0) -> Array:
	var best: Array = []
	var bd := radius
	var cands: Array = []
	if kancil:
		cands.append(["kancil", kancil])
	for f in foes:
		cands.append(["foe", f])
	for a in beasts:
		if not a.dead:
			cands.append(["beast", a])
	for c: Array in cands:
		var u: Unit = c[1]
		var d := rig.screen_of(Vector3(u.pos.x, 0.3, u.pos.y)).distance_to(sp)
		if d < bd:
			bd = d
			best = c
	return best

## The villager under a screen point, when the view is close enough to tell one from another.
func pick_person(sp: Vector2, rig_: CamRig) -> Unit:
	if rig_.zoom > 17.0:
		return null
	var px := rig_.vp_size().y / rig_.cam.size
	var best: Unit = null
	var radius := clampf(px * 0.16, 16.0, 52.0)
	var bd := radius * radius
	for l: Array[Unit] in _everyone:
		for u: Unit in l:
			if u.node.is_visible_in_tree():
				var base := u.node.global_position
				var feet := rig_.screen_of(base)
				var head := rig_.screen_of(base + Vector3.UP * (0.62 if u.age > 0 else 0.40))
				var nearest := Geometry2D.get_closest_point_to_segment(sp, feet, head)
				var d := nearest.distance_squared_to(sp)
				if d < bd:
					bd = d
					best = u
	return best

# ---------- the communities: dress and jobs ----------

## What a villager wears: the dress of their community whatever the job — except where the gear is the job
## (fisherman, hunter, miner), and a Chinese shopkeeper, who dresses as Baba or Nyonya.
func _kind(u: Unit) -> String:
	if u.work != null:
		match u.work.id:
			"jeti": return "nelayan"
			"pemburu": return "pemburu"
			"lombong": return "pelombong"
			"kedai":
				if u.comm == "cina":
					return "nyonya" if u.fem else "baba"
	return D.COMM_INFO[u.comm]["f" if u.fem else "m"]

## The dress of their people.
func _own_kind(u: Unit) -> String:
	return D.COMM_INFO[u.comm]["f" if u.fem else "m"]

# ---------- outfit sets: when work clothes win ----------
# Somebody who owns a set (Unit.garb, Outfits) wears it all day, except at the trades that are worked in working
# dress: fishers, hunters, miners and shopkeepers put it on when the day's work is done, keep it on until they
# leave the house next morning, and wear it all day when their community keeps a feast.
# Clothes never change before the player's eyes. Out of the picture, or with the camera far off, they simply have
# the other clothes on; somebody the camera is close to goes home, in by the door, and comes out changed. Nobody
# changes in the player's hand, in an act of a feast, in the sick-bed, asleep in the open, in the middle of a
# greeting or a custom, or with a load.

const WORK_DRESS := ["jeti", "pemburu", "lombong", "kedai"]
const WARDROBE_EVERY := 0.4    # seconds between looks at whether somebody with a set is dressed for the hour
const WATCH_ZOOM := 11.0       # the camera nearer than this: everybody in the picture is being watched
const CHANGE_REACH := 16.0     # tiles: no farther than this does somebody walk home only to change
var garb_pops := 0             # changes of clothes that could be seen (checks: there are none)

## Do work clothes win just now?
func _work_clothes(u: Unit) -> bool:
	if u.work == null or not WORK_DRESS.has(u.work.id) or on_holiday(u):
		return false
	if g.fest != null and not g.fest.today.is_empty() and (g.fest.today["comm"] as Array).has(u.comm):
		return false   # their feast: the good clothes all day
	return g.phase() == "work" or g.on_shift(u.work)

## What they should have on just now: [the dress, the set over it or ""].
func _attire(u: Unit) -> Array:
	if u.garb == "" or u.age == 0 or _work_clothes(u):
		return [_kind(u), ""]
	var own := _own_kind(u)
	return [own, u.garb if Outfits.figure(u.garb, own) != "" else ""]

## Have they on what the hour asks for?
func dressed(u: Unit) -> bool:
	var a := _attire(u)
	return u.kind == a[0] and u.togs == a[1]

## Have they their set on (as far as a set that has no figure yet can be on: it is, whenever work clothes do not win)?
func in_garb(u: Unit) -> bool:
	return u.garb != "" and (u.togs != "" or (not _work_clothes(u) and Outfits.figure(u.garb, _own_kind(u)) == ""))

## Is the player in a position to see their clothes change this instant?
func watched(u: Unit) -> bool:
	if not u.node.visible:
		return false   # indoors
	return u.near or (u.seen and rig != null and rig.zoom < WATCH_ZOOM)

## May their clothes change this instant?
func _may_change(u: Unit) -> bool:
	if u.led or u.director != null or u.held:
		return false
	if not u.node.visible:
		return true
	if u.lying or u.pack != "" or u.rite != "" or u.gr > 0.0 or u.state in ["haul", "pickup", "sleep", "enter", "exit"]:
		return false
	return not watched(u)

## Puts on what the hour asks for, if nobody can see it happen (or `sure`: the caller knows that nobody can).
## False: not now.
func _change(u: Unit, sure := false) -> bool:
	var a := _attire(u)
	if u.kind == a[0] and u.togs == a[1]:
		return true
	if not sure and not _may_change(u):
		return false
	garb_pops += int(watched(u))
	_reskin(u, a[0], a[1])
	return true

## Looked at a few times a second for whoever owns a set: dressed for the hour? If not, and nobody is looking, they
## are; if somebody is, and the day's work is done, they go home to change.
func _wardrobe(u: Unit) -> void:
	if dressed(u) or _change(u):
		return
	if u.togs != "" or not (u.state in ["idle", "stroll", "ev_walk", "ev_out"]) or u.mate != null or u.gr > 0.0 or u.rite != "" or u.ill > 0.0 or u.pack != "" or u.director != null:
		return
	if g.phase() == "sleep" or g.sky.raining or not has_door(u.home) or (u.work != null and g.on_shift(u.work) and not on_holiday(u)):
		return
	if u.pos.distance_squared_to(g.door(u.home)) > CHANGE_REACH * CHANGE_REACH:
		return   # too far for an evening: they change when nobody looks
	_leave_place(u)
	u.state = "change"
	u.speed = D.WALK
	u.lift = 0.0
	u.beat = null
	go(u, apart(u, _bed(u)))

## Gives somebody an outfit set ("" takes it away). They have it on at once where nobody can see that happen
## (`sure`: the caller knows nobody can: they stand behind a door); otherwise at their next change of clothes.
func give_garb(u: Unit, set_: String, sure := false) -> void:
	u.garb = set_ if Outfits.has(set_) and u.age > 0 else ""
	u.garb_t = 0.0
	if u.role == "villager" or u.role == "kin":
		_change(u, sure)

func _hire(u: Unit, b: Game.Bld) -> void:
	u.work = b
	if u.ill <= 0.0 and u.director == null and not (u.state in ["sleep", "home", "haul", "pickup"]):
		_leave_place(u)
		u.state = "idle"
		u.timer = randf_range(0.0, 1.5)

func _at_leisure(u: Unit) -> bool:
	return u.ill <= 0.0 and u.director == null and (u.work == null or off_hours or not g.on_shift(u.work) or on_holiday(u))

func _lying_scale(u: Unit) -> float:
	return 0.75 if u.lying else 1.0

func _set_lying(u: Unit, on: bool) -> void:
	if u.lying != on:
		u.lying = on
		u.node.scale *= 0.75 if on else 1.0 / 0.75

# ---------- places inside buildings (the artists' coordinates) ----------

## A point of a building's own frame (x toward +x, z toward the front) on the map.
func _world(b: Game.Bld, x: float, z: float) -> Vector2:
	var half := Vector2(b.w() * 0.5, b.d() * 0.5)
	var o := Vector2(x, z) - b.plan() * 0.5   # tools: a turned building keeps its own plan
	if b.flip:
		o.x = -o.x
	var cs := cos(b.rot)
	var sn := sin(b.rot)
	return Vector2(b.i, b.j) + half + Vector2(o.x * cs + o.y * sn, -o.x * sn + o.y * cs)

## A facing of a building's own frame (0 = toward the front, PI/2 = toward +x) as a direction on the map.
func _dir(b: Game.Bld, a: float) -> Vector2:
	var f := Vector2(-sin(a) if b.flip else sin(a), cos(a))
	var cs := cos(b.rot)
	var sn := sin(b.rot)
	return Vector2(f.x * cs + f.y * sn, -f.x * sn + f.y * cs)

## Where visitors go in a building, by level: [x, z, height, facing, seat, what they do there].
## What they do: eat (warung), shop (bazaar stall), drink (rice wine), square (great hall), pray, garden, bed (the sick).
## The number of spots is the cap on how many can be there at once.
func _spots(b: Game.Bld) -> Array:
	var key := b.id + str(b.lvl)
	if _spot_cache.has(key):
		return _spot_cache[key]
	var l: Array = []
	var lv := b.lvl
	match b.id:
		"warung":
			var tables := [Vector2(0.5, 1.6 if lv < 2 else 1.7), Vector2(1.46, 1.64)] if lv < 3 else [Vector2(0.42, 1.7), Vector2(1.66, 1.58)]
			for t: Vector2 in tables:
				l.append([t.x, t.y + 0.22, 0.02, PI, "floor", "eat"])
				if lv == 1 or t.x > 1.0:
					l.append([t.x, t.y - 0.22, 0.02, 0.0, "floor", "eat"])
				elif lv == 2:   # (behind the table are the counter's stools: their hats would touch)
					l.append([0.62, 2.32, 0.0, 0.2, "floor", "eat"])   # on the ground before the mat
				else:
					l.append([t.x - 0.28, t.y, 0.02, PI * 0.5, "floor", "eat"])   # at the table's end
				if lv < 3:
					for sx: float in [-0.28, 0.28]:
						var x := t.x + sx
						if absf(x - 0.78) > 0.03 and absf(x - 1.18) > 0.03 and x < 1.7:   # not the seats next to the roti stand
							l.append([x, t.y, 0.02, PI * 0.5 if sx < 0.0 else -PI * 0.5, "floor", "eat"])
			if lv == 1:
				l.append([0.16, 1.24, 0.0, 0.0, "stool", "eat"])
				l.append([1.7, 1.26, 0.0, 0.0, "stool", "eat"])
			else:
				for x: float in [0.34, 0.76]:
					l.append([x, 1.33, 0.0, PI, "stool", "eat"])
				l.append([0.98, 1.93, 0.0, 0.7, "floor", "eat"])   # on the ground before the stall, bowl in hand
			if lv < 3:
				l.append([0.2, 2.2, 0.0, 0.8, "floor", "eat"])   # stand: before the mat, clear of the awning's post
		"pasar":
			for x: float in ([0.52, 2.48] if lv == 1 else [0.52, 1.5, 2.48]):
				l.append([x - 0.2, 0.95, 0.0, PI, "", "shop"])
				l.append([x + 0.2, 0.95, 0.0, PI, "", "shop"])
			if lv >= 2:
				for x: float in [0.52, 2.48]:
					l.append([x - 0.2, 2.1, 0.0, PI, "", "shop"])
					l.append([x + 0.2, 2.1, 0.0, PI, "", "shop"])
				l.append([1.46, 2.9, 0.0, PI, "", "shop"])
			# and people looking about in the open aisles, where they can be seen
			for q: Vector3 in [Vector3(1.1, 1.62, PI * 0.5), Vector3(1.95, 1.62, -PI * 0.5), Vector3(1.5, 2.2, PI), Vector3(1.1, 1.12, PI), Vector3(1.95, 1.12, PI),
					Vector3(0.95, 2.3, 0.6), Vector3(2.2, 2.3, -0.6), Vector3(0.3, 1.62, PI * 0.5), Vector3(2.75, 1.62, -PI * 0.5)]:
				l.append([q.x, q.y, 0.0, q.z, "", "browse"])
		"balai":
			var y: float = [0.025, 0.035, 0.035][lv - 1]
			# little groups standing about the square, each facing its own middle
			var groups := [Vector3(1.2, 2.5, 3), Vector3(2.1, 2.45, 2), Vector3(2.95, 2.55, 3), Vector3(1.3, 3.4, 2), Vector3(2.2, 3.35, 3), Vector3(3.0, 3.4, 2)]
			for c: Vector3 in groups:
				for k in int(c.z):
					var a := k * TAU / c.z + c.x * 2.0
					l.append([c.x + sin(a) * 0.3, c.y + cos(a) * 0.3, y, a + PI, "", "square"])
			if lv < 3:   # on the two benches
				l.append([3.35, 3.81, 0.0, PI, "stool", "square"])
				l.append([3.8, 3.5, 0.0, -PI * 0.5, "stool", "square"])
			else:
				l.append([3.42, 3.7, y, PI, "", "square"])
				l.append([3.7, 3.4, y, -PI * 0.5, "", "square"])
		"masjid":
			for q: Vector2 in [Vector2(1.2, 2.6), Vector2(1.7, 2.35), Vector2(0.8, 2.6)]:
				l.append([q.x, q.y, 0.0, PI, "", "pray"])
		"tokong":
			for q: Vector2 in ([Vector2(1.5, 2.4), Vector2(1.2, 2.3), Vector2(1.8, 2.3)] if lv == 1 else [Vector2(1.15, 2.8), Vector2(1.85, 2.8), Vector2(0.7, 2.65)]):
				l.append([q.x, q.y, 0.0, PI, "", "pray"])
		"kuil":
			l.append([2.2, 2.75, 0.0, PI, "", "pray"])
			l.append([1.05, 1.3, 0.15, PI * 0.5, "", "pray"])
			l.append([1.95, 1.3, 0.15, -PI * 0.5, "", "pray"])
		"kaamatan":
			for q: Vector2 in [Vector2(1.1, 2.35), Vector2(1.6, 2.3), Vector2(1.3, 2.72), Vector2(1.85, 2.75)]:
				l.append([q.x, q.y, 0.0, PI * 0.5, "", "pray"])
		"gawai":
			for q: Vector2 in [Vector2(1.9, 1.5), Vector2(1.98, 2.1), Vector2(1.9, 2.65), Vector2(1.45, 2.9)]:
				l.append([q.x, q.y, 0.0, atan2(1.45 - q.x, 2.1 - q.y), "", "pray"])
		"lihing":
			if lv == 3:
				l.append([1.32, 1.6, 0.18, PI, "", "drink"])
				l.append([1.8, 1.6, 0.18, PI, "", "drink"])
			else:
				l.append([1.4, 1.35, 0.0, PI, "", "drink"])
			l.append([1.55, 1.9, 0.0, PI, "", "drink"])
		"padang", "sepak_raga", "sasar", "tepian":   # sports: where one plays and where one looks on
			l = Later.of("sports").spots(b.id, lv)
		"wakaf":   # seaside pavilion: the benches under the roof, the rail, and two with a line in the water
			var top: float = ModelsPlay.DECK
			for z: float in [2.02, 2.42]:
				l.append([0.56, z, top, PI * 0.5, "stool", "shore"])   # (on the front of the bench, the feet before it)
				l.append([1.44, z, top, -PI * 0.5, "stool", "shore"])
			l.append([0.78, 2.8, top, 0.0, "", "angle"])
			l.append([1.22, 2.8, top, 0.0, "", "angle"])
			l.append([0.42, 1.45, top, -PI * 0.5, "", "shore"])
			l.append([1.58, 1.45, top, PI * 0.5, "", "shore"])
			if lv >= 2:
				l.append([1.0, 2.22, top, 0.0, "", "shore"])
		"ikan_bakar":   # seaside grill: mats round the low tables out on the deck
			var top: float = ModelsPlay.DECK
			for t: Vector2 in ModelsPlay.GRILL_TABLES:
				for a: float in [0.0, PI * 0.5, PI, -PI * 0.5]:
					l.append([t.x + sin(a) * 0.3, t.y + cos(a) * 0.3, top, a + PI, "floor", "eat"])
		"wayang":   # shadow play: the mats before the screen, everybody turned towards it
			for q: Vector2 in ModelsPlay.wayang_seats(lv):
				l.append([q.x, q.y, 0.02, PI, "floor", "show"])
		"kedai_tuak":   # tavern: stools round the tables
			for t: Vector2 in ModelsTavern.tables(lv):
				for a: float in ModelsTavern.ROUND[lv - 1]:
					l.append([t.x + sin(a) * 0.3, t.y + cos(a) * 0.3, 0.022, a + PI, "stool", "pub"])
		"taman":
			for k in 4:
				var a := 0.5 + k * 1.45
				l.append([1.0 + sin(a) * 0.57, 1.0 + cos(a) * 0.57, 0.03, a + PI, "", "garden"])
		"tabib":
			l.append([0.905, 1.4, 0.47, PI * 0.5, "", "bed"])
			for z: float in Later.of("models_town").TABIB_COTS[lv - 1]:   # a bed more with each level, in the sick-bay beside the house
				l.append([Later.of("models_town").TABIB_COT_X - 0.055, z, Later.of("models_town").TABIB_COT_Y + 0.12, PI * 0.5, "", "bed"])
		"hospital":
			if lv == 1:
				for x: float in [0.42, 0.78, 1.14, 1.88, 2.22, 2.56]:
					l.append([x, 1.02, 0.41, 0.0, "", "bed"])
			else:
				for x: float in [1.26, 1.86, 2.18]:
					l.append([x, 0.9, 0.41, 0.0, "", "bed"])
				for z: float in [1.45, 1.75, 2.05]:
					l.append([0.73, z, 0.41, PI * 0.5, "", "bed"])
	for k in l.size():   # stand: moved clear of the posts and pots of this level (Review.audit)
		var v: Variant = LifeSpots.AT.get("%s@%d/g%d" % [b.id, lv, k]) if not Life.raw else null
		if v != null:
			l[k][0] = v.x
			l[k][1] = v.z
			l[k][2] = v.y
	if Life.raw:
		return l
	_spot_cache[key] = l
	return l

## Whoever holds spot k of a building (null if it is free).
func _guest(b: Game.Bld, k: int) -> Unit:
	if k < 0 or k >= b.guests.size():
		return null
	var u: Unit = b.guests[k]
	if u == null or u.gone or u.visit != b or u.place != k:
		return null
	return u

## A free spot of a building, chosen at random (-1: full).
func _free_spot(b: Game.Bld) -> int:
	var n := _spots(b).size()
	if b.guests.size() != n:
		b.guests.resize(n)
	var free: Array[int] = []
	for k in n:
		if _guest(b, k) == null:
			free.append(k)
	return free[randi() % free.size()] if not free.is_empty() else -1

## How many visitors (or patients) a building has room for, and how many are there or on their way.
func places(b: Game.Bld) -> int:
	return _spots(b).size()

func guests(b: Game.Bld) -> int:
	var n := 0
	for k in b.guests.size():
		if _guest(b, k) != null:
			n += 1
	return n

func _claim(u: Unit, b: Game.Bld, k: int) -> void:
	if D.B[b.id].has("pour") and not D.COMM_INFO[u.comm]["tuak"]:
		push_error("tavern: not a guest here")   # tavern: whoever asks, this never happens
		return
	_leave_place(u)
	b.guests[k] = u
	u.visit = b
	u.place = k

## Give up one's spot and stand up.
func _leave_place(u: Unit) -> void:
	if u.visit == null:
		return
	if u.place >= 0 and u.place < u.visit.guests.size() and u.visit.guests[u.place] == u:
		u.visit.guests[u.place] = null
	u.visit = null
	u.place = -1
	u.seat = ""
	u.hold = ""
	u.got = ""
	u.lift = 0.0
	u.song = false
	_set_lying(u, false)

## Is anybody playing on the square of this great hall?
func music(b: Game.Bld) -> bool:
	for k in mini(3, b.guests.size()):
		var u := _guest(b, k)
		if u != null and u.song and u.state == "ev_at":
			return true
	return false

## The way through the night bazaar between two points of its own frame: along the aisles (z 1.1 and z 2.18),
## changing aisle at a cross aisle (x 1.1 or x 1.95).
func _aisles(b: Game.Bld, from: Vector2, to: Vector2) -> PackedVector2Array:
	var a0 := 1.1 if from.y < 1.6 else 2.18
	var a1 := 1.1 if to.y < 1.6 else 2.18
	var pts: Array[Vector2] = [Vector2(from.x, a0)]
	if a0 != a1:
		var cx := 1.1 if (from.x + to.x) * 0.5 < 1.5 else 1.95
		pts.append(Vector2(cx, a0))
		pts.append(Vector2(cx, a1))
	pts.append(Vector2(to.x, a1))
	pts.append(to)
	var out := PackedVector2Array()
	for q in pts:
		out.append(_world(b, q.x, q.y))
	return out

const PASAR_GATE := Vector2(0.51, 2.95)

## Refresh what depends on the buildings: the places to go in the evening, the shops that need supplies, and the
## ritual leader standing at each place of worship.
func _sync_places() -> void:
	_eve.clear()
	_shops.clear()
	var faith: Array[Game.Bld] = []
	for b in g.blds:
		var def: Dictionary = D.B[b.id]
		if b.id != "jalan" and not D.is_decor(b.id) and b.mesh != null:
			Solid.of(b)   # stand
		if def.has("faith"):
			faith.append(b)
		if not g.wants(b).is_empty():
			_shops.append(b)
		var sp := _spots(b)
		if b.guests.size() != sp.size():
			b.guests.resize(sp.size())
		if not sp.is_empty() and sp[0][5] != "bed":
			_eve.append(b)
	for k in range(clergy.size() - 1, -1, -1):
		if not faith.has(clergy[k].work):
			clergy[k].gone = true
			clergy[k].node.queue_free()
			clergy.remove_at(k)
	for b in faith:
		var u: Unit = null
		for c in clergy:
			if c.work == b:
				u = c
		if u == null:
			u = _unit(D.COMM_INFO[D.B[b.id]["faith"]]["leader"], "clergy", Vector2(b.i, b.j))
			u.work = b
			clergy.append(u)
		var q := leader_at(b.id, clampi(b.lvl, 1, 3))   # stand
		u.pos = _world(b, q[0], q[1])
		u.lift = q[2]
		u.sl = u.lift
		u.origin = u.pos
		var d := _dir(b, q[3])
		u.face = d
		u.beat = null
		u.node.rotation.y = atan2(d.x, d.y)
		_place(u)

# Where the ritual leader stands at each place of worship, levels 1-3: [x, z, height, facing].
const LEADER := {
	"masjid": [[1.2, 2.0, 0.14, 0.0], [1.2, 1.45, 0.18, 0.0], [1.2, 1.45, 0.24, 0.0]],
	"tokong": [[1.5, 1.7, 0.0, 0.0], [1.5, 2.38, 0.0, 0.0], [1.5, 2.38, 0.0, 0.0]],
	"kuil": [[0.8, 2.72, 0.0, 0.0], [0.8, 2.72, 0.0, 0.0], [0.8, 2.72, 0.0, 0.0]],
	"kaamatan": [[2.4, 2.5, 0.0, PI], [2.4, 2.5, 0.0, PI], [2.4, 2.5, 0.0, PI]],
	"gawai": [[1.45, 2.1, 0.0, -PI * 0.5], [1.45, 2.1, 0.0, -PI * 0.5], [1.45, 2.1, 0.0, -PI * 0.5]],
}

static func leader_at(id: String, lvl: int) -> Array:   # stand
	var q: Array = LEADER[id][lvl - 1]
	var v: Variant = LifeSpots.AT.get("%s@%d/keeper" % [id, lvl]) if not Life.raw else null
	return q if v == null else [v.x, v.z, v.y, q[3]]

## The keepers of the places of worship go quietly about their day (see Life.KEEPER).
func _keeper(u: Unit, dt: float) -> void:
	var b := u.work
	if u.origin != Vector2.ZERO:   # back to their post after having been away with a director
		if u.state != "go":
			u.state = "go"
			u.beat = null
			u.speed = D.WALK
			go(u, g.door(b))
			u.path.append_array(indoors(b, u.path[u.path.size() - 1], u.origin))   # stand
		u.anim = "walk"
		if not step(u, dt):
			return
		u.origin = Vector2.ZERO
	u.state = "post"
	if u.gr > 0.0:
		_greeting(u, dt)
		return
	u.bt -= dt
	if u.beat == null or u.bt <= 0.0:
		var l := Life.keeper(b.id)
		u.bk = (u.bk + 1) % l.size() if u.beat != null else u.serial % l.size()
		u.beat = l[u.bk]
		u.bt = u.beat.secs
	u.anim = u.beat.anim
	_face(u, _dir(b, u.beat.face) if u.beat.turn else u.face, dt)

# ---------- carrying for the workshops ----------

## True if someone is already on the way to building `b` with resource `r`.
func on_way(b: Game.Bld, r: String) -> bool:
	for u in folk:
		if u.dst == b and u.cargo == r and (u.state == "haul" or u.state == "pickup"):
			return true
	return false

## A villager without a job makes themselves useful: brings a workshop the ingredients it is short of, or carries
## off finished goods that are piling up. False if nothing needs doing.
func _errand(u: Unit) -> bool:
	for b in _shops:
		if b.from == null or not g.blds.has(b.from):
			continue
		var f := g.to_fetch(b)
		if not f.is_empty() and job(u, g.piles.source(b, f[0], f[1]), b, f[0], f[1]):
			return true
	for b in g.blds:
		if b.idle_reason == "stock_full":
			var r := g.out_res(b)
			var q := g.load_of(b)
			var drop := b.drop if b.drop != null and g.blds.has(b.drop) else g.drop_for(u.pos, r)
			if q > 0.0 and drop != null and (r == "emas" or float(g.res[r]) < g.cap - 0.5) and not _fetching(b):
				return job(u, b, drop, r, q)
	return false

func _fetching(b: Game.Bld) -> bool:
	for u in folk:
		if u.src == b and u.state == "pickup":
			return true
	return false

# ---------- the evening ----------

## Choose somewhere to spend part of the evening and set off. False: nowhere to go (or enough for one evening).
func _go_out(u: Unit) -> bool:
	if u.went_day != g.day:
		u.went = {}
		u.went_day = g.day
	var late := g.phase() == "sleep"     # the night out: only where the lamps are still lit
	if late:
		if not _owl(u):
			return false
	elif u.went.size() >= 2 or g.sky.t > D.SLEEP_AT - 0.03 or randf() < 0.25:
		return false
	var c: Dictionary = D.COMM_INFO[u.comm]
	var total := 0.0
	var cands: Array = []
	for b in _eve:
		if u.went.has(b) and not late:
			continue
		var w := 0.0
		match b.id if not late else "@late":
			"@late": w = _late_wish(u, b)
			"warung": w = 3.0 if b.manned > 0 and (g.stock_of(b, "makanan") >= 1.0 or float(g.res["makanan"]) >= 1.0) else (0.4 if b.manned > 0 else 0.0)
			"pasar": w = 3.0 if b.manned > 0 else 0.0
			"balai": w = 2.0
			"lihing": w = (2.0 if float(g.res["tuak"]) + g.stock_of(b, "tuak") >= 1.0 else 0.3) if c["tuak"] else 0.0
			"kedai_tuak": w = 4.0 if c["tuak"] and b.manned > 0 and g.stock_of(b, "tuak") >= 1.0 else 0.0   # tavern
			"taman": w = 0.8
			"wakaf": w = 1.8 if g.sky.raining == false else 0.3   # the sea breeze of an evening
			"padang", "sepak_raga", "sasar", "tepian": w = g.sports.wish(b)   # sports
			"ikan_bakar": w = 3.4 if b.manned > 0 and float(g.res["ikan"]) >= 1.0 else 0.0
			"wayang": w = 3.8 if b.manned > 0 and not g.sky.raining else 0.0   # the show is on
			_: w = 2.5 if D.B[b.id].get("faith", "") == u.comm else 0.0   # one's own place of worship
		if w <= 0.0:
			continue
		w /= 1.0 + u.pos.distance_to(Vector2(b.i, b.j)) / 14.0
		cands.append([b, w])
		total += w
	# a few tries: the place drawn may be full
	for tries in 3:
		if cands.is_empty():
			return false
		var x := randf() * total
		var pick := 0
		for k in cands.size():
			x -= float(cands[k][1])
			if x <= 0.0:
				pick = k
				break
		var b: Game.Bld = cands[pick][0]
		var k := _free_spot(b)
		if k >= 0:
			_claim(u, b, k)
			u.stops = randi_range(3, 5) if b.id == "pasar" else 0
			_walk_in(u, true)
			return true
		total -= float(cands[pick][1])
		cands.remove_at(pick)
	return false

## Set off for one's spot: to the door by the paths, then straight in (through the bazaar: along its aisles).
func _walk_in(u: Unit, from_outside: bool) -> void:
	var b := u.visit
	var s: Array = _spots(b)[u.place]
	var here := u.pos
	u.state = "ev_walk"
	u.lift = 0.0
	u.seat = ""
	u.hold = ""
	u.speed = D.WALK
	u.mate = null
	if from_outside:
		go(u, g.door(b))
		if b.id == "pasar":
			u.path.append(_world(b, PASAR_GATE.x, PASAR_GATE.y))
			u.path.append_array(_aisles(b, PASAR_GATE, Vector2(s[0], s[1])))
		else:
			var before := _before_seat(b, s)
			u.path.append_array(indoors(b, u.path[u.path.size() - 1], before))   # stand
			if before != _world(b, s[0], s[1]):
				u.path.append(_world(b, s[0], s[1]))
	else:
		var o := _local(b, here)   # stand: also in a bazaar that was turned round
		u.path = _aisles(b, o, Vector2(s[0], s[1]))
		u.pi = 0
		u.speed = D.WALK * 0.6   # no hurry between the stalls

func _arrive_place(u: Unit) -> void:
	var b := u.visit
	var s: Array = _spots(b)[u.place]
	var at := Vector3(u.pos.x, 1.0, u.pos.y)
	u.state = "ev_at"
	u.lift = s[2]
	u.seat = s[4]
	u.face = _dir(b, s[3])
	u.got = ""
	u.hold = ""
	u.went[b] = true
	match s[5]:
		"eat":
			u.got = g.serve(b, u.comm, at)
			u.timer = randf_range(28.0, 42.0) if u.got != "" else randf_range(8.0, 12.0)
		"shop":
			u.got = g.serve(b, u.comm, at)
			u.timer = randf_range(7.0, 11.0)
		"drink":
			u.got = g.serve(b, u.comm, at)
			u.timer = randf_range(20.0, 32.0) if u.got != "" else randf_range(6.0, 9.0)
		"pub":   # tavern
			_sit_down(u)
		"square":
			if u.place < 3 and g.phase() == "evening":   # the first to come have brought their instruments
				u.song = true
				u.seat = "" if u.comm == "kadazan" or u.comm == "india" else "floor"
				u.face = Vector2(0.75, 0.65)
			elif u.place < 6:
				u.face = _world(b, 1.2, 2.5) - u.pos
			if randf() < 0.35:
				u.got = g.serve(b, u.comm, at)
			u.timer = randf_range(24.0, 40.0)
		"pray":
			if b.id == "kaamatan" or b.id == "gawai":
				if randf() < 0.5:
					u.got = g.serve(b, u.comm, at)
			elif b.id == "kuil":
				u.hold = "lamp"
			u.timer = randf_range(12.0, 18.0)
		"browse":
			u.timer = randf_range(5.0, 9.0)
		"sport", "gasing":   # sports: a game takes its time
			u.timer = randf_range(34.0, 50.0)
		_:
			u.timer = randf_range(12.0, 20.0)

## What a visitor is seen doing at their spot; when the time is up they move on.
func _at_place(u: Unit, dt: float) -> void:
	var b := u.visit
	if b == null or not g.blds.has(b) or u.place >= _spots(b).size():
		_leave_place(u)
		u.state = "idle"
		u.timer = 0.5
		return
	var s: Array = _spots(b)[u.place]
	_face(u, u.face, dt)
	if s[5] == "pub":   # tavern
		_at_table(u, dt)
		if u.timer > 0.0:
			return
	var beat := int(u.at / 3.5) + u.variant + u.place
	var chat := said(b.uid * 5 + u.place / 2, u.place)
	match s[5]:
		"eat": u.anim = "eat" if u.got != "" and beat % 4 != 3 else chat
		"shop": u.anim = ["point", "haggle", "talk", "haggle"][beat % 4]
		"browse": u.anim = ["idle", "talk", "look_up", "laugh", "listen"][beat % 5]
		"shore": u.anim = ["idle", "look_up", chat, "idle", "wave", chat][beat % 6]
		"show" when WayangShow.live != null and WayangShow.live.b == b and WayangShow.live.state != "off":   # they follow the play
			var md := WayangShow.live.mood()
			u.anim = md if md != "" and (md == "clap" or (u.place + u.variant) % 4 != 0) else "sit_floor"
		"show": u.anim = ["sit_floor", "sit_floor", "laugh", "sit_floor", "clap", "sit_floor", "point", "sit_floor"][(beat + int(u.at / 30.0)) % 8] if b.manned > 0 else chat
		"angle": u.anim = "fish" if beat % 5 != 4 else "wipe_brow"
		"sport": pass   # sports: the game leads them (Sports)
		"cheer": u.anim = ["watch", "clap", "watch", "cheer", chat, "watch", "point", "watch"][beat % 8]
		"gasing": u.anim = "gasing"
		"drink": u.anim = ("tuak_toast" if beat % 3 == 0 else "drink") if u.got != "" and beat % 3 != 2 else chat
		"square" when u.song: u.anim = Life.TUNE[u.comm]
		"square": u.anim = ["dance_free", "clap", "watch", "dance_free"][beat % 4] if u.place < 6 and music(b) else "drink" if u.got != "" and beat % 4 == 0 else (chat if beat % 7 != 6 else "clap")
		"pray":
			match b.id:
				"kaamatan", "gawai": u.anim = "clap" if beat % 3 == 0 else ("tuak_toast" if u.got != "" else "watch")
				"masjid": u.anim = "doa"
				"tokong": u.anim = "incense" if (u.serial + g.day) % 3 != 0 else "kneel_pray"
				_: u.anim = "idle"   # a lamp in the hand (see _arrive_place)
		_: u.anim = ["idle", "look_up", "talk", "idle"][beat % 4]
	if u.timer > 0.0:
		return
	if (s[5] == "shop" or s[5] == "browse") and u.stops > 0 and g.phase() == "evening":
		var k := _free_spot(b)
		if k >= 0:
			u.stops -= 1
			_claim(u, b, k)
			_walk_in(u, false)
			return
	# on their way: out by the way they came
	if g.phase() == "sleep":
		u.owl_day = g.day    # that was the night out
	var here := _local(b, u.pos)   # stand
	var before := _before_seat(b, s)
	var out := g.door(b) + Vector2(randf_range(-0.4, 0.4), randf_range(0.0, 0.4))
	_leave_place(u)
	u.state = "ev_out"
	u.speed = D.WALK
	if b.id == "pasar":
		u.path = _aisles(b, here, PASAR_GATE)
		u.path.append(out)
	else:
		u.path = indoors(b, before, out)   # stand
		if before.distance_squared_to(u.pos) > 0.01:
			u.path.insert(0, before)
			u.rose = u.pos
	u.pi = 0

## Where one stands to sit down on a seat of a building (one of its _spots): a step before the bench or the stool, if
## there is floor to stand on; else the seat itself. So nobody walks to it through the bench, or away.
func _before_seat(b: Game.Bld, s: Array) -> Vector2:
	var at := Vector2(s[0], s[1])
	if s[4] == "stool" and b.id in Solid.DECKS and b.mesh != null:
		var q := at + Vector2(sin(s[3]), cos(s[3])) * 0.24
		var gr := Solid.of(b)
		if gr.ready and absf(Solid.level(gr, q, s[2]) - float(s[2])) < 0.05:
			return _world(b, q.x, q.y)
	return _world(b, at.x, at.y)

# ---------- illness ----------

## One villager who is well takes ill (Game rolls for this every D.SICK_CHECK seconds).
func fall_ill() -> void:
	var well: Array[Unit] = []
	for u in folk:
		if u.ill <= 0.0 and not u.led and u.director == null and u.loot <= 0.0 and u.state != "haul" and u.state != "pickup":
			well.append(u)
	if well.is_empty():
		return
	var u: Unit = well[randi() % well.size()]
	_leave_place(u)
	u.ill = D.SICK_HOME
	u.state = "ill_new"
	g.hayat.mile(u, "ill")
	u.mate = null
	u.foe = null
	u.lift = 0.0
	u.node.visible = true

## Somewhere to be nursed: a free bed in the infirmary, else the healer's couch, else null (home). Both need
## someone working there.
func _care(u: Unit) -> Game.Bld:
	var best: Game.Bld = null
	for b in g.blds:
		if D.B[b.id].has("keep") and b.workers > 0 and _free_spot(b) >= 0:
			if best == null or (b.id == "hospital" and best.id != "hospital") or (b.id == best.id and u.pos.distance_squared_to(Vector2(b.i, b.j)) < u.pos.distance_squared_to(Vector2(best.i, best.j))):
				best = b
	return best

## The sick: they go to the infirmary or the healer if there is room, else home, and lie there until they are
## well. Medicine halves the time. Nobody dies of it; while ill they simply cannot work.
func _ill(u: Unit, dt: float) -> void:
	match u.state:
		"ill_go":
			u.anim = "walk"
			if u.visit != null and (not g.blds.has(u.visit) or _guest(u.visit, u.place) != u):
				_leave_place(u)
				u.state = "ill_again"
			elif step(u, dt):
				u.state = "ill_at"
				if u.visit != null:
					var s: Array = _spots(u.visit)[u.place]
					u.pos = _world(u.visit, s[0], s[1])
					u.lift = s[2]
					var d := _dir(u.visit, s[3])
					u.node.rotation.y = atan2(d.x, d.y)
					_set_lying(u, true)
					if g.dose(u.visit):
						u.ill *= D.SICK_UBAT
						g.floater.emit(Vector3(u.pos.x, 1.2, u.pos.y), "-1", "ubat")
				elif g.dose(null):
					u.ill *= D.SICK_UBAT
		"ill_at":
			u.ill -= dt
			if u.visit != null and not g.blds.has(u.visit):
				_leave_place(u)
				u.state = "ill_again"
				return
			u.anim = "lie_sick" if u.visit != null else "sit"
			u.node.visible = u.visit != null or u.home == null   # at home they are indoors
			if u.ill <= 0.0:
				var nursed := u.visit != null
				if not nursed and g.hayat.takes(u):   # a fever nobody tended has the last word, now and then
					u.ill = 5.0
					g.hayat.doom(u, "ill")
					return
				g.hayat.mile(u, "well")
				u.ill = 0.0
				u.node.visible = true
				if nursed:
					g.stats["cured"] = int(g.stats["cured"]) + 1
					var out := g.door(u.visit)
					_leave_place(u)
					u.pos = out
				u.state = "idle"
				u.speed = D.WALK
				u.timer = randf_range(0.5, 2.0)
		_:
			# just taken ill (or the sick-bed is gone): where to?
			var first := u.state == "ill_new"
			var b := _care(u)
			var t := D.SICK_HOME
			u.speed = D.WALK * 0.7
			u.lift = 0.0
			if b != null:
				t = D.SICK_WARD if b.id == "hospital" else D.SICK_TABIB
				_claim(u, b, _free_spot(b))
				go(u, g.door(b))
			else:
				go(u, _bed(u))
			t *= 1.0 - g.study("physic")
			u.ill = t if first else minf(u.ill, t)
			u.state = "ill_go"

# ---------- feast days ----------

## True while a villager's community keeps its feast: they do not go to work, and spend the day as in their free time.
func on_holiday(u: Unit) -> bool:
	return on_feast(u) and not g.selling.minds(u)

## The same, also for the one who keeps a market or a shop open meanwhile (Market).
func on_feast(u: Unit) -> bool:
	return g.fest != null and g.fest.off_work(u)

# ---------- the tavern ----------  # tavern
# Only the communities that drink keep it and sit in it (D.COMM_INFO "tuak"): see _hosts, _go_out, _claim and Walk.

## Where the player has said whose work it is (Bld.pref): somebody of another community, or somebody whose feast it
## is today, hands over to one of the chosen who is free, or changes places with one who works elsewhere.
func _dedicate(idle: Array[Unit]) -> void:
	for u in folk.duplicate():
		var b: Game.Bld = u.work
		if b == null or b.pref.is_empty() or (b.pref.has(u.comm) and not on_feast(u)):
			continue
		var v: Unit = null
		for q in idle:
			if _suits(q, b) and (v == null or q.pos.distance_squared_to(u.pos) < v.pos.distance_squared_to(u.pos)):
				v = q
		if v != null:
			idle.erase(v)
			_quit(u)
			_hire(v, b)
			idle.append(u)
			continue
		for q in folk:
			if q.work != null and q.work != b and q.work.pref.is_empty() and _suits(q, b) and D.may_work(u.comm, q.work.id) \
					and D.B[q.work.id].get("comm", "") != q.comm:
				v = q
				break
		if v != null:
			var other := v.work
			_quit(v)
			_quit(u)
			_hire(v, b)
			_hire(u, other)

func _suits(q: Unit, b: Game.Bld) -> bool:
	return b.pref.has(q.comm) and D.may_work(q.comm, b.id) and q.ill <= 0.0 and not on_feast(q)

## Somebody to keep the tavern or the brewery: an idle villager of a community that drinks, or one from another job, whose place an idle villager takes.
func _hosts(need: Dictionary, idle: Array[Unit]) -> void:
	for b: Game.Bld in need:
		if D.halal(b.id):
			continue
		for n in int(need[b]):
			var who: Unit = null
			for u in idle:
				if D.COMM_INFO[u.comm]["tuak"] and (who == null or u.pos.distance_squared_to(Vector2(b.i, b.j)) < who.pos.distance_squared_to(Vector2(b.i, b.j))):
					who = u
			if who != null:
				idle.erase(who)
				_hire(who, b)
				continue
			if idle.is_empty():
				return
			for u in folk:
				if u.work != null and D.COMM_INFO[u.comm]["tuak"] and D.halal(u.work.id) and D.B[u.work.id].get("comm", "") != u.comm:
					who = u
					break
			if who == null:
				return
			var other := who.work
			var stand_in: Unit = idle.pop_back()
			_quit(who)
			_hire(who, b)
			_hire(stand_in, other)

## At bedtime the tavern is still open for a while: its keepers and guests stay up, and see themselves home later.
func _up_late(u: Unit, on: bool) -> bool:
	if on:
		return true
	if u.state == "ev_out" and u.tipsy > 0:
		return true
	if u.visit != null and u.visit.id in LATE and (u.state == "ev_at" or u.state == "ev_walk"):
		return g.on_shift(u.visit) or u.state == "ev_at"   # at the table until they are told it is closing time
	if u.visit != null and u.visit.id in Later.of("sports").IDS:   # sports: no ball, rope or bow in the dark, and nobody in the water
		return false
	return _owl(u) and _late_place(u) != null

const LATE := ["kedai_tuak", "warung", "ikan_bakar", "wayang"]   # where the lamps stay lit after bedtime

## Is it this villager's turn to stay up tonight? One in D.OWLS each night, in turn; not twice in one night, and
## not after a cup in the evening.
func _owl(u: Unit) -> bool:
	return (u.serial + g.day) % D.OWLS == 0 and u.owl_day != g.day and u.ill <= 0.0 and u.home != null and not u.led and u.director == null

## How much a villager would like to go to a place that is open late, now: 0 if it is shut or about to shut, has
## nothing to serve, or is not for them.
func _late_wish(u: Unit, b: Game.Bld) -> float:
	if not (b.id in LATE) or b.manned <= 0 or b.woe != "" or not g.on_shift(b) or not D.in_shift(b.id, g.sky.t + D.LATE_LAST):
		return 0.0
	if b.id == "kedai_tuak":   # (whoever has had their cups for the day goes for supper instead)
		return 4.0 if D.COMM_INFO[u.comm]["tuak"] and u.tipsy < D.CUPS_MAX and g.stock_of(b, "tuak") >= 1.0 else 0.0
	if b.id == "ikan_bakar":
		return 3.0 if float(g.res["ikan"]) >= 1.0 else 0.0
	if b.id == "wayang":
		return 3.2 if not g.sky.raining else 0.0
	return 3.0 if g.stock_of(b, "makanan") >= 1.0 or float(g.res["makanan"]) >= 1.0 else 0.0

## A place open late with a seat free that this villager has not been to today, or null.
func _late_place(u: Unit) -> Game.Bld:
	for b in _eve:
		if _late_wish(u, b) > 0.0 and _free_spot(b) >= 0:
			return b
	return null

## In the afternoon the keeper fetches the evening's jars.
func _stock_up(u: Unit) -> bool:
	var b := u.work
	if not D.B[b.id].has("pour") or b.from == null or not g.blds.has(b.from):
		return false
	var f := g.to_fetch(b)
	return not f.is_empty() and job(u, b.from, b, f[0], f[1])

func _sit_down(u: Unit) -> void:
	u.cups = u.tipsy   # what they have had already today counts: never more than D.CUPS_MAX in all
	u.sip = 0.0
	u.timer = randf_range(8.0, 12.0)   # nobody serving: a chat, and on

## An evening at the tavern: a cup is poured, drunk among friends, perhaps another; the cheeks turn rosy and the talk louder. Not
## more than D.CUPS_MAX, and nobody ever comes to grief.
func _at_table(u: Unit, dt: float) -> void:
	var b := u.visit
	var open := g.on_shift(b)
	u.sip -= dt
	if u.sip <= 0.0 and open:
		if u.got != "":   # the cup is empty
			u.tipsy = maxi(u.tipsy, u.cups)
			u.got = ""
			u.hold = ""
		if u.cups < D.CUPS_MAX and (u.cups == 0 or (u.serial + g.day) % 3 != 0):
			u.got = g.serve(b, u.comm, Vector3(u.pos.x, 1.0, u.pos.y))
			if u.got != "":
				u.cups += 1
				u.hold = "tuak_cup"
				u.sip = randf_range(15.0, 19.0)
				u.timer = u.sip + randf_range(9.0, 14.0)
				if sfx != null and u.near:
					sfx.play_at("cup", u.node.position, 0.6)
			else:
				u.sip = 2.5   # the keeper is busy: in a moment
		else:
			u.sip = 100.0
	if not open and u.timer > 4.0:
		u.timer = randf_range(0.5, 4.0)   # closing time
		if u.got != "":
			u.tipsy = maxi(u.tipsy, u.cups)
	if u.got != "" and u.cups > 0 and u.sip < 9.0:
		u.tipsy = maxi(u.tipsy, u.cups)   # it begins to show
	# the table on the shared clock: cups up together, then everyone at their own; who has had enough sways, hums and laughs
	var seats: int = ModelsTavern.ROUND[b.lvl - 1].size()
	var table := u.place / seats
	var turn := int(clock / 6.0) + table * 2
	var k := (turn * 5 + u.place * 3) % 7
	if u.got != "" and turn % 3 == 0:
		u.anim = "tuak_toast"
	elif u.got != "" and k < 3:
		u.anim = "drink"
	elif u.tipsy > 0 and k < 5:
		u.anim = "merry" if k != 3 else "laugh"
	else:
		u.anim = said(b.uid * 5 + table, u.place)
