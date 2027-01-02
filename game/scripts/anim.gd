class_name Anim
extends RefCounted
## The animation framework: how villagers move. chars.gd sculpts people, this file moves them, anims_*.gd say what
## they do. Game code only needs Chars.pose / look / set_mood / set_item (see chars.gd); this guide is for animators.
##
## ===== HOW TO ADD ANIMATIONS (a complete example) =====
## 1. Make game/scripts/anims_farm.gd:
##
##      class_name AnimsFarm
##      extends RefCounted
##      const J := Anim.J
##
##      static func install() -> void:
##          Anim.register_item("alu", _alu, "r")                       # a held item (mesh builder, usual slot)
##          Anim.register("pound", {"fn": _pound, "len": 1.2, "items": {"r": "alu"}, "face": "focus"})
##
##      static func _alu() -> ArrayMesh:                               # grip at the origin, shaft along +y
##          var b := MB.new()
##          b.cyl(0.018, 0.022, 0.4, 0, -0.2, 0, Color(0.5, 0.35, 0.2), MB.WOOD, 7)
##          return b.build()
##
##      static func _pound(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
##          var up := Anim.hill(r.ph, 0.0, 0.45, 0.5, 0.62)            # slow lift, quick drop
##          p[J.HIPS] = Vector3(0, -0.012 + up * 0.012, 0)             # knees give by themselves
##          p[J.CHEST] = Vector3(0.28 - up * 0.3, 0, 0)
##          Anim.tool(p, Vector3(0.0, 0.2 + up * 0.13, 0.15), Vector3.ZERO, 0.07)   # both hands on the pestle
##
## 2. Add ONE line to INSTALLERS below:  func() -> void: AnimsFarm.install(),
## 3. Look at it:  --sheet="s:petani_f:0:pound:8"  draws 8 frames of one cycle in a row, facing the camera.
##    s:<kind>:<variant>:<anim>:<frames>[:<age>[:<heading>[:<from>:<to>]]]   heading 0.25 = towards the camera, 0.75 = side;
##    from / to pick a part of the cycle (0..1). Single figures: c:<kind>:<variant>:<anim>:<seconds>:<heading>:<age>:<mood>.
##    Add --zoom=3 (smaller = closer) and --at=x,z for close-ups. Check arcs, silhouettes, feet, hands on their targets.
##
## ===== THE POSE =====
## fn(p, r, t, k) fills p, a PackedVector3Array indexed by J, already reset to "standing upright, arms hanging".
##   t = seconds (personal tempo included), k = seconds since this animation began, r.ph = 0..1 through the cycle,
##   r = the figure: r.kind, r.folk, r.rest, r.age (0 child, 1 adult, 2 elder), r.skirt, r.female, r.seed, r.vel (ground speed).
## Units are those of the model: a standing adult is 0.59 tall. +x = the figure's own LEFT, +y up, +z the way it faces.
## All points are given where they would be on the RESTING figure, and travel with the space they are given in:
##   ROOT stays put on the ground (tables, tools standing on the floor, the other end of a litter), CHEST and HIPS follow
##   the body, HEAD follows the head (mouth, brow, cheek).  Handy points: shoulder (+-0.093, 0.29, 0), navel (0, 0.19, 0.09),
##   chest front (0, 0.26, 0.08), mouth (0, 0.37, 0.15), eyes y 0.425, crown y 0.58, hanging hand (+-0.12, 0.162, 0.03).
##   An arm reaches 0.138 from its shoulder and stretches (cartoon style) up to 1.45 times that.
##
##   J.HIPS   offset of the pelvis (metres of model space; y -0.085 = sitting on the ground, +0.048 = on a 0.13 stool)
##   J.HIPR   pelvis turn, J.CHEST bend at the waist, J.HEAD neck: (x + = forward / down, y + = turn to own left, z + = tilt to own right)
##   J.ARM_L / ARM_R   shoulder: (x raise forward: 1.57 = level, 3 = overhead; y swing inward; z out to the side)
##   J.ELB_L / ELB_R   (x elbow flex, y twist)     J.HND_L / HND_R   wrist turn (x + = palm bends forward)
##   J.TGT_* and J.IK_*   hand target; use hand(), which fills them. IK = (weight 0..1, space, elbow out)
##   J.FOOT_L / FOOT_R offset of the foot from where it stands (feet are ALWAYS solved: move the hips and the knees bend)
##   J.LEG_L / LEG_R   (x foot pitch, + = on tiptoe; y toes outward; z knee outward)
##   J.ITEM_L / ITEM_R turn of the held item, in the space of its hand target (chest when the arm is not targeted):
##            0 = shaft upright, x 1.57 = pointing forward, z 1.57 = pointing to own right
##   J.LOAD_P / LOAD_R nudge of whatever sits in the slots both, head, back, shoulder, waist (bouncing loads)
##   J.PROP_P / R / S and J.PROP2_P / R / S   place, turn and size of free props in ROOT space: a tossed ball, a spinning top
##   J.FACE   (x eyes closed 0..1, y mouth openness 0..1, z brows up)   J.EXPR (x mouth shape 0..5, y 1 = laughing eyes, z brow tilt + sad - stern)
##
## ===== HELPERS =====
##   hand(p, L or R or BOTH, point, space, elbow_out)   put a hand on a point (BOTH mirrors x)
##   reach(p, side, point, weight, space, elbow_out)    the same, blended in by weight (gestures on top of a pose)
##   arm(p, side, raise, out, swing_in, flex)           plain joint angles       palm(p, side, turn)
##   foot(p, side, offset, pitch, toes_out, knee_out)   legs(p, side, swing, out, lift)  a leg by angles (kicks, lunges)
##   tool(p, grip, turn, other_hand_at, space)          two-handed tool: right hand at grip, left further along the shaft
##   seat(p, style)  cross-legged / side-sitting / kneeling / stool / squat        lie(p, roll)  lying down
##   mood(p, name)   talk(p, t)   gaze(p, yaw, pitch)   mirror(p)
##   seg(c, a, b) eased 0..1    hill(c, a, b, c, d) up and down again    bump(c, a, b) one hump    osc(t, hz, phase)
##   key poses instead of code: const SONG := [[0.0, {J.CHEST: Vector3(...)}], [0.4, {...}], ...]; register with "keys": SONG
##   (times in seconds, last = first for a loop; a fn may still be given and runs afterwards for extras).
##
## Seats: Chars.set_seat(node, "stool") plays any standing animation (talk, laugh, drink, swat, clap ...) sitting down;
##   r.sit tells a pose function about it. ROOT targets do not move with the seat, CHEST / HEAD / HIPS targets do.
##
## ===== SPEC =====  register(name, {...}) - every key but fn / keys is optional
##   fn, keys, len (seconds of one cycle, default 2), loop (default true; false = plays once, r.ph stops at 1),
##   items {slot: id}: slots r l both head back shoulder waist prop prop2; id may be "@own" (what this person normally
##     carries), "@weapon" (own, also when it is usually sheathed), "@tool" (hoe, pick ...), "@sickle", "@rod",
##     "@load" (what they carry home).
##     Slots not named are empty. Swap a prop in mid-animation with r.show("prop", "disc").
##   face (mood name), stride (model units covered per cycle: makes the cycle follow the real ground speed),
##   rate_max (cycles per second), pace (ground speed that looks best), seated, lying (feet follow the hips), blend (seconds).
## Slots: r / l grip at the origin with the shaft along +y and the working side towards +z. both: centred between the
##   hands. head: stands on the crown. back: against the shoulder blades. shoulder: on the right shoulder. waist: belly.
##   Two people with one litter: both play the same animation, the rear one turned round, the litter is a prop of the first.
##
## ===== PERFORMANCE =====  up to 120 people are posed every frame, on phones, in this language.
##   Chars.pose does less for people who are small on the screen or out of sight, so an animation may skip frames.
##   No strings, dictionaries, arrays or lambdas inside fn; a dozen sines are fine. Use Vector3 assignments, not += chains.
##   Never call get_bone_global_pose() on a figure while it is being posed: the drawn pose is then only half updated.
##   Figures are ONE skinned mesh (a Skeleton3D); each held item is one more draw. Prefer one item per person.

enum J { HIPS, HIPR, CHEST, HEAD,
	ARM_L, ELB_L, HND_L, TGT_L, IK_L, ARM_R, ELB_R, HND_R, TGT_R, IK_R,
	FOOT_L, LEG_L, FOOT_R, LEG_R, ITEM_L, ITEM_R, LOAD_P, LOAD_R,
	PROP_P, PROP_R, PROP_S, PROP2_P, PROP2_R, PROP2_S, FACE, EXPR, COUNT }

## Bones of the shared skeleton. SOFT_*: cloth tails that lag behind (head, front sash, back), E: earrings and knots of hair.
enum B { HIPS, CHEST, HEAD, LID, MOUTH, BROW_L, BROW_R, SOFT_H, SOFT_F, SOFT_B,
	UARM_L, FARM_L, HAND_L, UARM_R, FARM_R, HAND_R, THIGH_L, SHIN_L, FOOT_L, THIGH_R, SHIN_R, FOOT_R, EYES, SOFT_E, COUNT }

const L := 0
const R := 1
const BOTH := 2
enum { CHEST, ROOT, HEAD, HIPS }                          # spaces for hand targets
enum { CROSSED, SIDE, KNEEL, STOOL, SQUAT, LEGS_OUT }     # ways to sit

# joints of the resting figure
const HIP := 0.135
const P_HIP := Vector3(0, 0.135, 0)
const P_WAIST := Vector3(0, 0.175, 0)
const P_NECK := Vector3(0, 0.312, 0)
const P_SHOULDER := Vector3(0.093, 0.29, 0)               # left; the right one is mirrored
const ELBOW := Vector3(0.022, -0.068, 0.002)              # from the shoulder
const WRIST := Vector3(0.004, -0.04, 0.016)               # from the elbow
const GRIP := Vector3(0.001, -0.02, 0.012)                # from the wrist: what the palm closes on
const P_THIGH := Vector3(0.045, 0.135, 0)
const THIGH := 0.063
const SHIN := 0.045
const ANKLE := 0.027
const P_LID := Vector3(0, 0.416, 0.066)   # below the iris so the upper lash travels further
const P_MOUTH := Vector3(0, 0.37, 0.04)
const P_BROW := Vector3(0.062, 0.4695, 0.13)
const MOUTH_STEP := PI / 3.0                              # the mouths sit round a drum inside the head

const SLOTS := ["r", "l", "both", "head", "back", "shoulder", "waist", "prop", "prop2"]

## Mood name -> [eyes closed, mouth open, brows up, mouth shape, laughing eyes, brow tilt]
## Mouth shapes: 0 resting, 1 smile, 2 open, 3 "o", 4 sad, 5 wide grin.
const MOODS := {
	"neutral": [0.0, 0.0, 0.0, 0, 0, 0.0],
	"happy": [0.0, 0.0, 0.3, 1, 0, 0.0],
	"laugh": [1.0, 0.8, 0.6, 5, 1, 0.0],
	"cheer": [0.0, 1.0, 1.0, 5, 0, 0.0],
	"talk": [0.0, 0.5, 0.2, 2, 0, 0.0],
	"surprise": [0.0, 1.0, 1.0, 3, 0, 0.0],
	"sad": [0.22, 0.0, 0.2, 4, 0, 1.0],
	"focus": [0.12, 0.0, -0.4, 0, 0, -0.5],
	"angry": [0.05, 0.6, -0.7, 2, 0, -1.0],
	"sleep": [1.0, 0.0, 0.0, 0, 0, 0.0],
	"pain": [1.0, 0.4, -0.2, 4, 0, 1.0],
	"calm": [0.3, 0.0, 0.0, 1, 0, 0.0],
}

## Files that add animations. ADD YOURS HERE, one line each (wrapped in a lambda so that load order does not matter).
static var INSTALLERS: Array[Callable] = [
	func() -> void: Later.of("anims_core").install(),
	func() -> void: Later.of("anims_hurt").install(),
	func() -> void: Later.of("anims_work").install(),
	func() -> void: Later.of("anims_pen").install(),
	func() -> void: Later.of("anims_rescue").install(),
	func() -> void: Later.of("anims_home").install(),
	func() -> void: Later.of("anims_fest").install(),
	func() -> void: Later.of("anims_pentas").install(),
	func() -> void: Later.of("anims_life").install(),
	func() -> void: Later.of("anims_sport").install(),
	func() -> void: Later.of("anims_tour").install(),
	func() -> void: Later.of("anims_sights").install(),
	func() -> void: Later.of("anims_water").install(),
	func() -> void: Later.of("anims_tavern").install(),   # tavern
	func() -> void: Later.of("anims_fight").install(),
	func() -> void: Later.of("anims_variety").install(),
	func() -> void: Later.of("anims_customs").install(),
	func() -> void: Later.of("anims_mat").install(),   # the night of the long mat, and a thing that goes along a row (PassRow)
	func() -> void: Later.of("anims_moving").install(),   # the sling, the sledge, the raft
	func() -> void: Later.of("anims_court").install(),
	func() -> void: Later.of("anims_wood").install(),   # the wood chain
	func() -> void: Later.of("anims_cloth").install(),  # the cloth chain
	func() -> void: Later.of("anims_metal").install(),   # the metal chain
	func() -> void: Later.of("anims_grill").install(),
	func() -> void: Later.of("anims_homewater").install(),
	func() -> void: Later.of("anims_market").install(),   # at the counter
	func() -> void: Later.of("anims_armour").install(),   # the Armourer's Shed, and how a shield is borne
	func() -> void: Later.of("anims_day").install(),   # the hours of the day
	func() -> void: Later.of("anims_stall").install(),   # at the cloth stall
	func() -> void: Later.of("anims_boats").install(),   # the longboat, the lighters
	func() -> void: Later.of("anims_outing").install(),   # the litter and the royal elephant
	func() -> void: Later.of("anims_ghost").install(),   # the glove puppets and the joss paper of the Hungry Ghost nights
	func() -> void: Later.of("anims_tamil").install(),   # the Tamil mornings: the pot, the kolam, oil and lamps
	func() -> void: Later.of("anims_hands").install(),   # weddings, a child's first days
	func() -> void: Later.of("anims_rice").install(),   # the rice comes home; and a file of people who hold on to one another (ActMarch)
	func() -> void: Later.of("anims_raya").install(),   # the last nights of Ramadan, Hari Raya and Haji: the great pan, ketupat, lamps, the drum
	func() -> void: Later.of("anims_taboh").install(),   # the Iban gongs and drum, and those who dance to them one at a time
	func() -> void: Later.of("anims_begin").install(),   # small beginnings: a first bath, the last ears, the bird, sowing, treading the yarn
	func() -> void: Later.of("anims_temple").install(),   # the road to the temple, the walk over the embers
]

static var ANIMS := {}      # name -> spec
static var ITEMS := {}      # item id -> {fn, slot, mesh}
static var twice := PackedStringArray()   # names given out a second time: one of the two would show the other's thing (ReviewHold)
static var _ready := false
static var _serial := 0

# ---------- registry ----------

static func ready() -> void:
	if _ready:
		return
	_ready = true
	Chars.register_items()
	for f in INSTALLERS:
		f.call()

## Adds (or replaces) an animation. See SPEC above.
static func register(name: String, spec: Dictionary) -> void:
	var s := {"fn": Callable(), "len": 2.0, "loop": true, "items": {}, "face": "neutral", "stride": 0.0, "rate_max": 2.5, "pace": 0.0,
		"seated": false, "lying": false, "moving": spec.has("stride"), "variants": 1, "blend": 0.25}
	s.merge(spec, true)
	if s.has("keys"):   # key poses are unpacked once
		var times := PackedFloat32Array()
		var frames: Array = []
		for kf: Array in s["keys"]:
			times.append(kf[0])
			var f := PackedVector3Array()
			f.resize(J.COUNT)
			_reset(f)
			for j: int in kf[1]:
				f[j] = kf[1][j]
			frames.append(f)
		s["times"] = times
		s["frames"] = frames
		s["len"] = times[times.size() - 1]
	if ANIMS.has(name) and not twice.has(name):
		twice.append(name)
	ANIMS[name] = s

## Adds a held item: fn() returns its mesh (built once, on first use); slot is where it usually goes.
static func register_item(id: String, fn: Callable, slot := "r") -> void:
	if ITEMS.has(id) and not twice.has(id):
		twice.append(id)
	ITEMS[id] = {"fn": fn, "slot": slot, "mesh": null}

static func item(id: String) -> ArrayMesh:
	if not ITEMS.has(id):
		push_warning("unknown item " + id)
		return null
	var e: Dictionary = ITEMS[id]
	if e["mesh"] == null:
		e["mesh"] = (e["fn"] as Callable).call()
	return e["mesh"]

# ---------- the figure ----------

## One person: its skeleton, what it holds and what it needs to remember between frames.
class Rig extends RefCounted:
	var kind := ""
	var rest := ""         # how it stands when idle: staff shoulder hold clasp fan proud ready cane
	var folk := ""         # community costumes: "worker", "miner" or "elder" (clergy, bards)
	var own := ""          # the item it normally carries
	var age := 1
	var skirt := false
	var female := false
	var way := 0           # greeting: 0 nod, 1 salam, 2 fist in palm, 3 palms together
	var sit := -1          # seat given by Chars.set_seat (CROSSED .. LEGS_OUT), -1 = on its feet
	var cue2 := Vector3.ZERO  # a second point for two people who act together (Customs): the bowed head, the feet
	var cue := Vector3.ZERO   # for animations led from outside (Chars.set_cue): "angle" reads a bite, the pull, the catch held up
	var tidy := false      # at a counter: the hoe or the basket they came with is put by
	var bowl := false      # holds a rice bowl and chopsticks at mealtimes
	var hurt := 0          # the sign of a wound worn (AnimsHurt): with a sling the left arm lies in it whatever is played
	var armed := false     # own item stays sheathed except for fighting
	var seed := 0          # 0 = no personal variation (review sheets)
	var pole := 1.0        # a carrying pole: on the right shoulder (1), the left (-1), or on its way across the neck (Cargo, AnimsCore._carry_pole)
	var pole_t0 := 0.0     # ...when it was taken up, and when the pose was last made
	var pole_at := 0.0
	var pid := 0           # the person's own number, where somebody has told it (Chars.set_person): who of the old walks with a stick
	var stick := ""        # the walking stick an elder goes about with ("" = none): an item for the hand like any other
	var tip := Vector3.ZERO   # ...and where its tip is this frame (ROOT space: on the ground while it is planted), in whose hand
	var tip_on := -1          # (L or R; -1 = the stick is not led by its tip just now)
	var tip_from := Vector3.ZERO
	var tip_was := false
	var dress_v := 0       # what the figure has on, as Chars.make and Chars.redress were told it (look, set, whose face)
	var dress_g := ""
	var dress_w := ""
	var tempo := 1.0
	var blink := 3.4       # seconds between blinks
	var root: Node3D
	var skel: Skeleton3D
	var body: MeshInstance3D   # the one welded mesh of the figure (Chars.redress changes it)
	var head_top := 0.58   # where a load on the head stands
	var head_s := 1.0      # children have bigger heads
	var head_w := 0.165    # half the width of the head with whatever is on it (ElbowRoom)
	var head_up := Vector3.UP   # and which way it is up
	var head_turn := Quaternion.IDENTITY   # and how it is held altogether
	var head_far := PackedVector3Array()   # what stands out from its middle, to every side (Chars._head_reach; empty: nothing)
	var head_at := Vector3(0, 0.432, 0)   # the middle of the head as it is held now, in the figure's own space
	# the current animation
	var anim := ""
	var prev := ""
	var spec := {}
	var fn: Callable
	var has_fn := false
	var frames: Array = []
	var times := PackedFloat32Array()
	var length := 2.0
	var loop := true
	var lying := false
	var stoops := true
	var can_sit := true
	var stride := 0.0
	var rate_max := 2.5
	var t0 := 0.0
	var last := -1.0
	var ph := 0.0
	var p := PackedVector3Array()
	# blending
	var blend := 0.0
	var from: Array[Quaternion] = []
	var from_hip := Vector3.ZERO
	# ground speed
	var vel := 0.0
	var goes := false      # somebody of the kampung (not a figure walking on the spot to be looked at): held up, they stand
	# in a crowd (AnimsWait): how loosely the present animation is taken, which stance and since when, what they are late for
	var loose := 0
	var w_on := 0
	var w_n := -1
	var w_hush := false
	var w_anim := ""
	var pend := ""
	var pend_t := 0.0
	var hush := false      # beside the dead, at prayer: still and quiet (Heed)
	var clasp := Vector3.ZERO   # hand in hand: where the two hands meet (ROOT space), which hand, and how far it is there
	var clasp_side := 0
	var clasp_on := false
	var clasp_w := 0.0
	var still := 0.0       # seconds they have walked without getting anywhere
	var halt := 0.0        # 0 walking .. 1 standing
	var px := 0.0
	var pz := 0.0
	# feet that stay where they were put (Tread): per foot how far it is from where the animation has it, and how far turned
	var roams := false         # has been seen to go somewhere: not a figure in a picture, on a stage, in a boat
	var small := 1.0           # setting off and stopping: the steps are so much shorter
	var tread := false         # the rest holds since the last pose
	var tr_err := PackedVector3Array([Vector3.ZERO, Vector3.ZERO])
	var tr_twist := PackedFloat32Array([0.0, 0.0])
	var tr_foot := PackedVector3Array([Vector3.ZERO, Vector3.ZERO])   # where it was drawn, in the world (y: over the ground)
	var tr_z := PackedFloat32Array([0.0, 0.0])
	var tr_step := -1          # standing: the foot that is being set right, and how far along that is
	var tr_t := 0.0
	var tr_borne := 0.0
	var tr_pos := Vector3.ZERO
	var tr_yaw := 0.0
	var tr_vel := 0.0
	var tr_anim := ""
	var tr_lean := Vector3.ZERO   # forward, to the left, the head ahead of the turn
	var lext := PackedFloat32Array([1.0, 1.0])   # stretch of the legs
	# held things: per slot a mesh node (made on demand) and what it shows
	var nodes: Array[MeshInstance3D] = [null, null, null, null, null, null, null, null, null]
	var ids := PackedStringArray(["", "", "", "", "", "", "", "", ""])
	var fixed := PackedStringArray(["", "", "", "", "", "", "", "", ""])   # overrides by Chars.set_item
	var active := PackedInt32Array()
	# what it weighs and how it hangs (Heft)
	var heft := 0.0        # 0 nothing to speak of .. 1 tin ore
	var long := PackedVector3Array([Vector3.ZERO, Vector3.ZERO])   # slots r, l: how far the handle reaches
	var hangs := PackedByteArray([0, 0])
	var pole_on := false
	var sways := false
	var sw := Vector3.ZERO
	var sw_v := Vector3.ZERO
	var sw_yaw := 0.0
	var sw_vel := 0.0
	# face
	var m_base := [0.0, 0.0, 0.0, 0, 0, 0.0]
	var mood := ""
	var lid := -1.0
	var joy := -1
	var mouth := -1.0
	var gape := -1.0
	var brow := Vector2(-9, -9)
	# gaze
	var look_on := false
	var look_at := Vector3.ZERO
	var look := Vector2.ZERO
	var look_by := 0       # who has them look there: 0 nobody, 1 the scene they are in (Chars.look), 2 a passing glance, 3 Heed
	var sh := 0.0          # the shoulders, which follow the head a little later
	# stretch of the arms, secondary motion
	var ext := PackedFloat32Array([1.0, 1.0])
	var grip := PackedVector3Array([Vector3.ZERO, Vector3.ZERO])
	var sa := Vector3.ZERO
	var sv := Vector3.ZERO
	var s_hip := Vector3.ZERO
	var s_yaw := 0.0
	var s_root := 0.0
	var s_vel := 0.0
	var skip := 0
	var was_full := true

	## Repeatable pseudo-random number 0..1 for this person (n picks one of many).
	func rnd(n: int) -> float:
		var h := sin(float(seed * 127 + n * 311) * 12.9898) * 43758.5453
		return h - floorf(h)

	## Changes what a slot shows during an animation ("" = nothing).
	func show(slot: String, id: String) -> void:
		var k := SLOTS.find(slot)
		if ids[k] != id and fixed[k] == "":
			_set_slot(k, id)

	func _set_slot(k: int, id: String) -> void:
		ids[k] = id
		if k < 6:
			Heft.taken(self, k, id)
		var mi := nodes[k]
		if id == "" or id == "none":
			if mi != null:
				mi.visible = false
		else:
			if mi == null:
				mi = MeshInstance3D.new()
				mi.layers = Terrain.SMALL
				nodes[k] = mi
				root.add_child(mi)
			mi.mesh = Anim.item(id)
			mi.visible = true
		active = PackedInt32Array()
		for q in ids.size():
			if ids[q] != "" and ids[q] != "none":
				active.append(q)

# ---------- helpers for pose functions ----------

## Eased 0 -> 1 while c goes from a to b.
static func seg(c: float, a: float, b: float) -> float:
	return smoothstep(a, b, c)

## Eased up between a and b, held, down between c0 and d.
static func hill(c: float, a: float, b: float, c0: float, d: float) -> float:
	return smoothstep(a, b, c) - smoothstep(c0, d, c)

## One smooth hump between a and b.
static func bump(c: float, a: float, b: float) -> float:
	return sin(PI * (c - a) / (b - a)) if c > a and c < b else 0.0

## Sine by frequency in cycles per second; phase in cycles.
static func osc(t: float, hz: float, phase := 0.0) -> float:
	return sin((t * hz + phase) * TAU)

## Puts a hand on a point of a space (see the guide above). BOTH mirrors the point for the right hand.
static func hand(p: PackedVector3Array, side: int, at: Vector3, space := CHEST, out := 0.0) -> void:
	if side != R:
		p[J.TGT_L] = at
		p[J.IK_L] = Vector3(1.0, space, out)
	if side != L:
		p[J.TGT_R] = Vector3(-at.x, at.y, at.z) if side == BOTH else at
		p[J.IK_R] = Vector3(1.0, space, out)

## Like hand(), mixed over the arm's joint angles by weight w: for gestures that come and go.
static func reach(p: PackedVector3Array, side: int, at: Vector3, w: float, space := CHEST, out := 0.0) -> void:
	if w <= 0.001:
		return
	if side != R:
		p[J.TGT_L] = at
		p[J.IK_L] = Vector3(w, space, out)
	if side != L:
		p[J.TGT_R] = Vector3(-at.x, at.y, at.z) if side == BOTH else at
		p[J.IK_R] = Vector3(w, space, out)

## Arm by joint angles: raise forward (1.57 level), out to the side, swing inward, elbow flex.
static func arm(p: PackedVector3Array, side: int, raise: float, out := 0.1, inward := 0.0, flex := 0.15) -> void:
	if side != R:
		p[J.ARM_L] = Vector3(raise, inward, out)
		p[J.ELB_L] = Vector3(flex, 0, 0)
	if side != L:
		p[J.ARM_R] = Vector3(raise, inward, out)
		p[J.ELB_R] = Vector3(flex, 0, 0)

static func palm(p: PackedVector3Array, side: int, turn: Vector3) -> void:
	if side != R:
		p[J.HND_L] = turn
	if side != L:
		p[J.HND_R] = turn

## Foot offset from its standing place, pitch (+ = tiptoe), toes and knee outward. BOTH mirrors x.
static func foot(p: PackedVector3Array, side: int, off: Vector3, pitch := 0.0, toes := 0.0, knee := 0.0) -> void:
	if side != R:
		p[J.FOOT_L] = off
		p[J.LEG_L] = Vector3(pitch, toes, knee)
	if side != L:
		p[J.FOOT_R] = Vector3(-off.x, off.y, off.z) if side == BOTH else off
		p[J.LEG_R] = Vector3(pitch, toes, knee)

## Leg by angles from the hip: swing (+ = forward), out, lift (0 straight .. 1 folded). Set J.HIPS first.
static func legs(p: PackedVector3Array, side: int, swing: float, out := 0.06, lift := 0.0) -> void:
	var ln := (THIGH + SHIN) * (1.0 - lift * 0.6)
	var s := 1.0 if side == L else -1.0
	var v := Vector3(s * sin(out), -cos(out) * cos(swing), cos(out) * sin(swing)) * ln
	var off := v + p[J.HIPS] + Vector3(0, THIGH + SHIN, 0)
	foot(p, side, off, clampf(-swing * 0.6, -1.2, 0.5) if off.y > 0.01 else clampf(-swing * 0.35, 0.0, 0.5), out * 0.6, out * 0.5)

## Two-handed tool: the right hand grips it at a point, turned by an Euler angle (0 = shaft upright, x + = leaning
## forward); the left hand takes the shaft other metres further along +y (negative = below).
static func tool(p: PackedVector3Array, grip: Vector3, turn: Vector3, other := 0.07, space := CHEST, out := 0.3) -> void:
	p[J.TGT_R] = grip
	p[J.IK_R] = Vector3(1.0, space, out)
	p[J.ITEM_R] = turn
	p[J.TGT_L] = grip + Quaternion.from_euler(turn) * Vector3(0, other, 0)
	p[J.IK_L] = Vector3(1.0, space, out)

## Sits the figure down; hands and torso are left to the animation.
static func seat(p: PackedVector3Array, style: int) -> void:
	match style:
		CROSSED:
			p[J.HIPS] = Vector3(0, -0.083, -0.02)
			foot(p, L, Vector3(-0.055, -0.006, 0.05), 0.25, 0.9, 1.25)
			foot(p, R, Vector3(0.055, 0.004, 0.066), 0.25, 0.9, 1.25)
		SIDE:   # bersimpuh: knees together to one side, feet tucked behind
			p[J.HIPS] = Vector3(0, -0.08, 0)
			p[J.HIPR] = Vector3(0, -0.45, 0)
			p[J.CHEST] = Vector3(0.04, 0.4, 0)
			foot(p, L, Vector3(-0.02, -0.004, 0.012), 1.2, 0.0, 0.15)
			foot(p, R, Vector3(-0.055, -0.004, -0.02), 1.2, 0.3, 0.3)
		KNEEL:
			p[J.HIPS] = Vector3(0, -0.062, -0.025)
			foot(p, BOTH, Vector3(-0.012, -0.004, -0.045), 1.35, 0.0, 0.25)
		STOOL:
			p[J.HIPS] = Vector3(0, 0.048, -0.01)
			foot(p, BOTH, Vector3(0.0, 0.035, 0.066), 0.1, 0.1, 0.12)
		SQUAT:
			p[J.HIPS] = Vector3(0, -0.066, -0.03)
			foot(p, BOTH, Vector3(0.018, 0, 0.012), 0.0, 0.35, 0.65)
		_:      # legs stretched out in front
			p[J.HIPS] = Vector3(0, -0.083, -0.03)
			foot(p, BOTH, Vector3(0.012, 0.0, 0.066), -1.0, 0.25, 0.2)

## Lies the figure down along z with the head towards -z. roll 0 = on the back, -1.3 = on its right side, facing
## -x, +1.3 = on its left side, facing +x.
## Register the animation with "lying": true, so that the feet are placed relative to the hips.
static func lie(p: PackedVector3Array, roll := 0.0, height := 0.085, slope := 0.16) -> void:
	p[J.HIPS] = Vector3(0, height - HIP, 0.12)
	p[J.HIPR] = (Quaternion(Vector3.RIGHT, -PI * 0.5 + slope) * Quaternion(Vector3.UP, roll)).get_euler()

static func mood(p: PackedVector3Array, name: String) -> void:
	var m: Array = MOODS[name]
	p[J.FACE] = Vector3(m[0], m[1], m[2])
	p[J.EXPR] = Vector3(m[3], m[4], m[5])

## Mouth chattering in irregular bursts; quiet 0..1 closes it.
static func talk(p: PackedVector3Array, t: float, quiet := 0.0) -> void:
	var on := smoothstep(-0.55, -0.2, sin(t * 1.7) + sin(t * 0.63 + 1.0) * 0.6)
	var o := absf(sin(t * 9.0) * 0.6 + sin(t * 14.3) * 0.4) * on * (1.0 - quiet)
	p[J.EXPR].x = 2.0 if o > 0.16 else 1.0
	p[J.FACE].y = o

static func gaze(p: PackedVector3Array, yaw: float, pitch: float) -> void:
	p[J.HEAD] += Vector3(pitch, yaw, 0)

## Swaps left and right of the whole pose.
static func mirror(p: PackedVector3Array) -> void:
	for j: int in [J.HIPS, J.PROP_P, J.PROP2_P, J.LOAD_P]:
		p[j].x = -p[j].x
	for j: int in [J.HIPR, J.CHEST, J.HEAD, J.ITEM_L, J.ITEM_R, J.PROP_R, J.PROP2_R, J.LOAD_R]:
		p[j] = Vector3(p[j].x, -p[j].y, -p[j].z)
	for j: int in [J.TGT_L, J.TGT_R, J.FOOT_L, J.FOOT_R]:
		p[j].x = -p[j].x
	for q in 5:
		var a := p[J.ARM_L + q]
		p[J.ARM_L + q] = p[J.ARM_R + q]
		p[J.ARM_R + q] = a
	for j: int in [J.FOOT_L, J.LEG_L]:
		var a := p[j]
		p[j] = p[j + 2]
		p[j + 2] = a
	var i := p[J.ITEM_L]
	p[J.ITEM_L] = p[J.ITEM_R]
	p[J.ITEM_R] = i

# ---------- running an animation ----------

static func _reset(p: PackedVector3Array) -> void:
	p.fill(Vector3.ZERO)
	p[J.ARM_L] = Vector3(0, 0, 0.1)
	p[J.ARM_R] = Vector3(0, 0, 0.1)
	p[J.ELB_L] = Vector3(0.12, 0, 0)
	p[J.ELB_R] = Vector3(0.12, 0, 0)
	p[J.PROP_S] = Vector3.ONE
	p[J.PROP2_S] = Vector3.ONE

static func _switch(r: Rig, anim: String, t: float) -> void:
	if not ANIMS.has(anim):
		push_warning("unknown animation " + anim)
		ANIMS[anim] = ANIMS["idle"]
	var s: Dictionary = ANIMS[anim]
	var walked := r.stride > 0.0 and r.roams
	if r.anim != "":   # remember where every joint is and ease out of it
		r.blend = s["blend"]
		r.from.resize(B.COUNT)
		for b in B.COUNT:
			r.from[b] = r.skel.get_bone_pose_rotation(b)
		r.from_hip = r.skel.get_bone_pose_position(B.HIPS)
	r.tip_from = r.tip
	r.tip_was = r.tip_on >= 0
	r.prev = r.anim
	r.anim = anim
	r.was_full = true
	r.spec = s
	r.fn = s["fn"]
	r.has_fn = r.fn.is_valid()
	r.frames = s.get("frames", [])
	r.times = s.get("times", PackedFloat32Array())
	r.length = s["len"]
	r.loop = s["loop"]
	r.lying = s["lying"]
	r.stoops = r.age == 2 and not r.lying
	r.loose = AnimsWait.LOOSE.get(anim, 0)
	r.can_sit = not (r.lying or s["seated"] or s["moving"])
	r.stride = s["stride"]
	r.rate_max = s["rate_max"]
	r.t0 = t
	if not (r.roams and r.stride > 0.0):
		r.ph = fposmod(t * r.tempo + (AnimsWait.lag(r) if r.loose > 0 else 0.0), r.length) / r.length if r.loop else 0.0
	elif not walked:   # setting off: with the left foot or the right, which leaves the ground now
		r.ph = 0.5 if r.seed % 2 == 0 else 0.0
	r.px = r.root.position.x
	r.pz = r.root.position.z
	_face_base(r)
	_equip(r)

## Something else within the same animation: the joints ease into it from where they are, the feet step into it (Tread).
static func ease_from(r: Rig, secs: float) -> void:
	r.blend = secs
	r.from.resize(B.COUNT)
	for b in B.COUNT:
		r.from[b] = r.skel.get_bone_pose_rotation(b)
	r.from_hip = r.skel.get_bone_pose_position(B.HIPS)
	r.t0 = r.last
	r.tr_anim = ""
	r.tip_from = r.tip
	r.tip_was = r.tip_on >= 0

static func _face_base(r: Rig) -> void:
	var name: String = r.mood
	if name == "" or r.spec.get("face", "neutral") in ["sleep", "laugh", "pain"]:
		name = r.spec.get("face", "neutral")
	r.m_base = MOODS.get(name, MOODS["neutral"])

## Hands the figure what the animation asks for, unless Chars.set_item has fixed a slot.
static func _equip(r: Rig) -> void:
	var items: Dictionary = r.spec["items"]
	for k in SLOTS.size():
		var id: String = items.get(SLOTS[k], "")
		if id.begins_with("@"):
			id = Chars.item_for(r, id)
		if r.fixed[k] != "":
			id = r.fixed[k]
		if r.ids[k] != id:
			r._set_slot(k, id)

# what the camera sees, worked out once a frame
static var _frame := -1
static var _cam_on := false
static var _cam_at := Vector3.ZERO
static var _cam_x := Vector3.RIGHT
static var _cam_y := Vector3.UP
static var _cam_w := 1.0
static var _cam_h := 1.0
static var _cam_px := 100.0      # pixels per unit
static var _every := PackedInt32Array([1, 1, 1, 1])   # frames between poses: middling, small, out of sight, tiny

static var _short := PackedInt32Array([1, 1, 1, 1, 1])  # the same as they are taken: more while the scripts are too slow; and the tall
const TALL := 110.0       # pixels: whoever stands taller than this on the screen is posed in every picture, come what may

# Smooth mode. People of middling size on the screen are posed about 30 times a second, small ones 22, tiny ones 15:
# that halves the work, and is why a kampung on a screen that draws 60 pictures a second still moves like 30.
# While the device keeps close to its screen's rate (60 at most) they are posed twice as often instead: every picture
# for the middling, 30 and 22 for the small and the tiny. When the rate dips, back to the thrifty spacing, and the next
# try waits longer each time, so a phone that cannot hold it settles down instead of going to and fro. Never in Saver.
const POSE_GAP := [0.032, 0.045, 0.4, 0.066]          # seconds between poses: middling, small, out of sight, tiny
const POSE_GAP_SMOOTH := [0.0167, 0.032, 0.4, 0.045]
const SMOOTH_ON := 0.93        # of the wanted rate, held for SMOOTH_HOLD seconds: go smooth
const SMOOTH_OFF := 0.86       # under this for SMOOTH_DROP seconds: back to thrifty
const SMOOTH_HOLD := 2.0
const SMOOTH_DROP := 1.2
const SMOOTH_WAIT := 8.0       # seconds before the next try, doubled after each drop up to SMOOTH_WAIT_MAX
const SMOOTH_WAIT_MAX := 120.0
static var smooth := false
static var fps := 0.0          # pictures a second lately (shown in Settings)
static var force_smooth := -1  # checks: 0 never, 1 always
static var _tick_us := 0
static var _gap := 0.0         # seconds a picture, smoothed
static var _well := 0.0        # seconds the rate has held
static var _ill := 0.0         # seconds it has been short
static var _wait := 0.0
static var _back := SMOOTH_WAIT
static var _want := 0.0

## The rate the screen can show, 60 at most: what "smooth" has to hold.
static func wanted_fps() -> float:
	if _want <= 0.0:
		var hz := DisplayServer.screen_get_refresh_rate()
		_want = clampf(hz if hz > 1.0 else 60.0, 30.0, 60.0)
	return PaintPace.at if PaintPace.at > 0.0 else _want

## Once a picture: measures the rate and decides whether there is room for smooth poses.
static func _steer() -> void:
	var now := Luck.usec()
	var real := (now - _tick_us) / 1000000.0
	var first := _tick_us == 0
	_tick_us = now
	if first or real > 0.5 or real <= 0.0:   # just begun, or back from another app
		return
	judge(real)

## One picture took `real` seconds: keeps the rate and switches smooth poses on or off (see above).
static func judge(real: float) -> void:
	_gap = real if _gap <= 0.0 else lerpf(_gap, real, 0.06)
	fps = 1.0 / _gap
	if force_smooth >= 0:
		smooth = force_smooth == 1
		return
	if Prefs.low or PaintPace.at > 0.0:
		smooth = false
		_well = 0.0
		return
	var want := wanted_fps()
	if smooth:
		if fps < want * SMOOTH_OFF:
			_ill += real
			if _ill >= SMOOTH_DROP:
				smooth = false
				_wait = _back
				_back = minf(_back * 2.0, SMOOTH_WAIT_MAX)
				_well = 0.0
		else:
			_ill = maxf(0.0, _ill - real * 0.5)
			_well += real
			if _well > 45.0:   # it holds: forget the earlier stumbles
				_back = SMOOTH_WAIT
	else:
		_wait -= real
		_well = _well + real if fps >= want * SMOOTH_ON else 0.0
		if _wait <= 0.0 and _well >= SMOOTH_HOLD:
			smooth = true
			_ill = 0.0
			_well = 0.0

## A photograph for the album is about to be taken here (AlbumEye): where, and how far round it (w; 0 = none). Everybody
## there is posed in full, whatever the player's own camera sees.
static var photo := Vector4.ZERO

static func in_photo(p: Vector3) -> bool:
	return photo.w > 0.0 and Vector2(p.x - photo.x, p.z - photo.z).length_squared() < photo.w * photo.w

static func _survey(n: Node3D) -> void:
	_frame = Engine.get_process_frames()
	var vp := n.get_viewport()
	var cam := vp.get_camera_3d()
	_cam_on = cam != null and (Eyes.on or cam.projection == Camera3D.PROJECTION_ORTHOGONAL)
	if not _cam_on:
		return
	var xf := cam.global_transform
	var sz := vp.get_visible_rect().size
	_cam_at = xf.origin
	_cam_x = xf.basis.x
	_cam_y = xf.basis.y
	_cam_h = cam.size * 0.5 + 0.7   # a margin for shadows and tall loads
	_cam_w = cam.size * 0.5 * sz.x / maxf(1.0, sz.y) + 0.7
	_cam_px = float(vp.get_texture().get_height() if vp is SubViewport else (vp as Window).size.y) / cam.size
	if Eyes.on:   # (of whoever stands a tile away)
		_cam_px *= cam.size * 0.5
	_steer()
	# Use measured wall time: at 3x game speed a 60 Hz picture still has
	# only 16.7 ms of CPU time. Ignore single-frame jitter near a divisor.
	_pose_intervals(_gap if _gap > 0.0 else 1.0 / wanted_fps())

static func _pose_intervals(seconds: float) -> void:
	var gap: Array = POSE_GAP_SMOOTH if smooth else POSE_GAP
	for k in 4:
		var frames := float(gap[k]) / maxf(0.004, seconds)
		if absf(frames - _every[k]) > 0.6:
			_every[k] = maxi(1, roundi(frames))
	# Keep midsize gestures at display cadence on 60–90 Hz screens when
	# there is room. At 120 Hz every other frame already gives 60 poses/s.
	if smooth and seconds > 1.0 / 110.0:
		_every[0] = 1
	# while the scripts are what is too slow (Turns), a pose in every picture is what everybody in the picture waits for: then
	# those who are small on it move their limbs every second picture (they still go along in every one)
	var share := Turns.now()
	_short[0] = maxi(_every[0], 2 if share >= 3 else 1)
	_short[1] = maxi(_every[1], 2 if share >= 2 else 1)
	_short[2] = _every[2]
	_short[3] = maxi(_every[3], mini(share, 3))
	_short[4] = 2 if share >= 4 else 1

## Poses a figure at time t. lod 0 = everything; 1 = no face, gaze, wrists or cloth; 2 = as 1, renewed every third call;
## -1 = chosen from its size on the screen: everything for people taller than 70 pixels, everything at half rate down
## to 36, then lod 1 at 20 or 15 poses a second, and hardly any work for those out of sight. A figure outside the tree is always posed in full.
static func pose(n: Node3D, anim: String, t: float, lod := 0) -> void:
	var r: Rig = n.get_meta(&"rig")
	if lod < 0 and r.loose > 0 and r.anim != anim and AnimsWait.late(r, anim, t):
		anim = r.anim   # (a crowd does not take up something new all at once)
	if lod != 0 and r.anim == anim and r.last >= 0.0:
		if lod > 1:
			r.skip += 1
			if (r.skip + r.seed) % 3 != 0:
				return
		elif lod < 0:
			lod = 0
			if n.is_inside_tree() and not in_photo(n.position):
				var now := Engine.get_process_frames()
				if _frame != now:
					_survey(n)
				if _cam_on:
					var d := n.position - _cam_at
					var ev := 1
					if not Eyes.sees(n.position, 0.7) if Eyes.on else (absf(d.dot(_cam_x)) > _cam_w or absf(d.dot(_cam_y)) > _cam_h):
						lod = 1
						ev = _short[2]
					else:
						var px := _cam_px * n.scale.y * 0.55
						if Eyes.on:
							px *= Eyes.size(n.position)
						if px < 36.0:
							lod = 1
							ev = _short[1] if px > 20.0 else _short[3]
						elif px < 70.0:
							ev = _short[0]
						elif px < TALL:
							ev = _short[4]
					if ev > 1 and (now + r.seed) % ev != 0:
						return
	elif lod < 0:
		lod = 0
	if r.anim != anim:
		_switch(r, anim, t)
		if r.last < 0.0:
			r.last = t
	var dt := clampf(t - r.last, 0.0, 0.6)
	r.last = t
	var k := t - r.t0
	# where we are in the cycle; steps follow the ground actually covered
	if r.stride > 0.0:
		var at := n.position
		var dx := at.x - r.px
		var dz := at.z - r.pz
		r.px = at.x
		r.pz = at.z
		if dt > 0.0:
			var v := sqrt(dx * dx + dz * dz) / dt
			if v < 6.0:
				r.vel = lerpf(r.vel, v, 1.0 - exp(-dt * (22.0 if r.roams else 10.0)))
			var rate := 1.0 / r.length
			r.small = 1.0
			if r.roams:   # slowly: short steps rather than slow ones; turning on the spot is a step or two as well
				var full := r.stride * n.scale.y
				rate = clampf(r.vel / full + (absf(angle_difference(r.tr_yaw, n.rotation.y)) / dt * 0.3 if r.tread else 0.0), 0.6 * rate, r.rate_max * (1.0 + maxf(0.0, 1.0 - n.scale.y) * 0.9))
				r.small = minf(1.0, r.vel / (full * rate))
			elif r.vel > 0.12:
				r.roams = n.is_inside_tree()
				var sc := n.scale.y   # short legs take more steps
				rate = clampf(r.vel / (r.stride * sc), rate * 0.5, r.rate_max * (1.0 + maxf(0.0, 1.0 - sc) * 0.9))
			if r.goes:
				r.still = r.still + dt if v < 0.04 else 0.0
				r.halt = move_toward(r.halt, 1.0 if r.still > 0.2 and HALTS.has(anim) else 0.0, dt * 6.0)
				rate *= 1.0 - r.halt
			r.ph = fposmod(r.ph + rate * dt, 1.0)
	else:
		if r.vel > 0.0:
			r.vel = maxf(0.0, r.vel - dt * 4.0)
		if r.loop:
			t *= r.tempo
			if r.loose > 0:
				t += AnimsWait.lag(r)
			r.ph = fposmod(t, r.length) / r.length
		else:
			r.ph = clampf(k / r.length, 0.0, 1.0)
	# the pose
	var p := r.p
	p.fill(Vector3.ZERO)
	p[J.ARM_L] = Vector3(0, 0, 0.1)
	p[J.ARM_R] = Vector3(0, 0, 0.1)
	p[J.ELB_L] = Vector3(0.12, 0, 0)
	p[J.ELB_R] = Vector3(0.12, 0, 0)
	p[J.PROP_S] = Vector3.ONE
	p[J.PROP2_S] = Vector3.ONE
	var m := r.m_base
	p[J.FACE] = Vector3(m[0], m[1], m[2])
	p[J.EXPR] = Vector3(m[3], m[4], m[5])
	if not r.frames.is_empty():
		_keyed(r, p)
	if r.has_fn and (r.loose != 1 or r.seed == 0 or not AnimsWait.stand(p, r, t)):
		r.fn.call(p, r, t, k)
	if r.clasp_w > 0.0 or r.clasp_on:
		AnimsWait.hold(p, r, dt)
	if r.halt > 0.0 and r.stride > 0.0:
		_halted(p, t, r.halt)
	if r.sit >= 0 and r.can_sit:   # any standing animation can be played on a seat
		var bend := p[J.CHEST]
		p[J.HIPR] = Vector3.ZERO
		p[J.CHEST] = Vector3.ZERO
		seat(p, SIDE if r.sit == CROSSED and r.skirt and r.female else r.sit)
		p[J.CHEST] += bend
	if r.hurt & AnimsHurt.SLING:
		AnimsHurt.wear(p)
	# age: a slight stoop, the head held up to see
	if r.stoops:
		p[J.CHEST].x += 0.2
		p[J.HEAD].x -= 0.13
	# an elder's walking stick: planted, leant on, laid across the knees (AnimsCore.stick); last, so that it holds whatever
	# the animation did with that hand
	var treads := r.roams and lod == 0 and r.sit < 0 and not r.lying and not bool(r.spec["seated"])
	if treads:
		Tread.tick(r, p, dt)
	else:
		r.tread = false
	r.tip_on = -1
	if r.stick != "" and (r.ids[0] == r.stick or r.ids[1] == r.stick):
		AnimsCore.stick(p, r, t)
	if lod == 0:
		if r.long[0].z != 0.0 or r.long[1].z != 0.0:
			Heft.clear(r, p)
		if r.sways:
			if Prefs.low:
				r.sw = Vector3.ZERO
			elif dt > 0.0:
				Heft.swing(r, p, dt)
	_solve(r, p, t, dt, lod)

## The ways of walking that become standing when nothing moves: whoever is held up does not go on stepping on the spot.
const HALTS := {"walk": 1, "stroll": 1, "run": 1, "walk_yawn": 1, "walk_brisk": 1, "walk_wipe": 1, "walk_tired": 1, "walk_hum": 1, "walk_look": 1, "child_skip": 1, "rain_walk": 1,
	"carry": 1, "carry_head": 1, "carry_pole": 1, "carry_log": 1, "carry_back": 1, "carry_pair": 1, "tipsy_walk": 1, "hurt_walk": 1, "lamp_walk": 1, "torch_walk": 1, "guide_walk": 1,
	"lantern_walk": 1, "procession": 1, "wade": 1, "wade_load": 1, "pail_run": 1, "cs_lalu": 1, "ry_walk": 1}

static func _halted(p: PackedVector3Array, t: float, h: float) -> void:
	var sh := sin(t * 0.8)
	p[J.FOOT_L] = p[J.FOOT_L].lerp(Vector3.ZERO, h)
	p[J.FOOT_R] = p[J.FOOT_R].lerp(Vector3.ZERO, h)
	p[J.LEG_L] = p[J.LEG_L].lerp(Vector3(0, 0.2, 0.1), h)
	p[J.LEG_R] = p[J.LEG_R].lerp(Vector3(0, 0.2, 0.1), h)
	p[J.HIPS] = p[J.HIPS].lerp(Vector3(sh * 0.009, -0.004, 0), h)
	p[J.HIPR] = p[J.HIPR].lerp(Vector3(0, 0, sh * 0.045), h)
	p[J.CHEST] = p[J.CHEST].lerp(Vector3(0.02, 0, -sh * 0.07), h)
	for j: int in [J.ARM_L, J.ARM_R]:
		p[j].x = lerpf(p[j].x, 0.03, h * 0.85)
	p[J.ELB_L].x = lerpf(p[J.ELB_L].x, 0.15, h * 0.85)
	p[J.ELB_R].x = lerpf(p[J.ELB_R].x, 0.15, h * 0.85)

## Key poses: eased from one to the next.
static func _keyed(r: Rig, p: PackedVector3Array) -> void:
	var c := r.ph * r.length
	var k := 0
	var last := r.times.size() - 2
	while k < last and c >= r.times[k + 1]:
		k += 1
	var a: PackedVector3Array = r.frames[k]
	var b: PackedVector3Array = r.frames[k + 1]
	var w := smoothstep(r.times[k], r.times[k + 1], c)
	for j in J.FACE:
		p[j] = a[j].lerp(b[j], w)
	p[J.IK_L].y = a[J.IK_L].y if a[J.IK_L].x > 0.0 else b[J.IK_L].y   # spaces do not mix
	p[J.IK_R].y = a[J.IK_R].y if a[J.IK_R].x > 0.0 else b[J.IK_R].y

# elbow triangle, prepared: |upper + turned forearm| as a cosine of the flex
const _A := 0.022 * 0.005
const _S2 := 0.022 * 0.022 + 0.068 * 0.068 + 0.002 * 0.002 + 0.005 * 0.005 + 0.06 * 0.06 + 0.028 * 0.028
const _ARM_MAX := 0.1369
const _LEG2 := THIGH * THIGH + SHIN * SHIN
const _LEGM := 2.0 * THIGH * SHIN
const _FWD := Quaternion(-0.70710678, 0, 0, 0.70710678)   # arm raised level

static func _solve(r: Rig, p: PackedVector3Array, t: float, dt: float, lod: int) -> void:
	var sk := r.skel
	var full := lod == 0 or r.was_full   # the first cheap pose still leaves face and wrists in order
	r.was_full = lod == 0
	var hp := p[J.HIPS] + P_HIP
	var qh := Quaternion.from_euler(p[J.HIPR])
	var ch := p[J.CHEST]
	var hd := p[J.HEAD]
	if full:
		ch.x += sin(t * 2.2) * 0.012   # breathing
		ch.y += r.sh
		if r.look_on or r.look.length_squared() > 0.0001 or r.sh != 0.0:
			_look(r, hd, ch.y + p[J.HIPR].y, dt)
			hd += Vector3(r.look.y, r.look.x, 0)
	var qc := Quaternion.from_euler(ch)
	var qn := Quaternion.from_euler(hd)
	var bw := 0.0
	if r.blend > 0.0:
		var since := r.last - r.t0
		bw = 1.0 - smoothstep(0.0, r.blend, since)
		if since < 0.0 or bw <= 0.0:
			r.blend = 0.0
			bw = 0.0
		else:
			hp = hp.lerp(r.from_hip, bw)
			qh = qh.slerp(r.from[B.HIPS], bw)
			qc = qc.slerp(r.from[B.CHEST], bw)
			qn = qn.slerp(r.from[B.HEAD], bw)
	sk.set_bone_pose_position(B.HIPS, hp)
	sk.set_bone_pose_rotation(B.HIPS, qh)
	sk.set_bone_pose_rotation(B.CHEST, qc)
	sk.set_bone_pose_rotation(B.HEAD, qn)
	var qg := qh * qc
	var cg := hp + qh * (P_WAIST - P_HIP)
	r.head_at = cg + qg * (P_NECK - P_WAIST + qn * Vector3(0, 0.12 * r.head_s, 0))
	r.head_turn = qg * qn
	r.head_up = r.head_turn * Vector3.UP
	var holds := not r.active.is_empty()
	# arms
	for side in 2:
		var o := side * 5
		var s := 1.0 - 2.0 * side
		var ik := p[J.IK_L + o]
		var q1: Quaternion
		var q2: Quaternion
		var ext := 1.0
		if ik.x < 0.999:
			var a := p[J.ARM_L + o]
			q1 = Quaternion.from_euler(Vector3(-a.x, -s * a.y, s * a.z))
			var e := p[J.ELB_L + o]
			q2 = Quaternion(Vector3.RIGHT, -e.x)
			if e.y != 0.0:
				q2 = q2 * Quaternion(Vector3.UP, -s * e.y)
		if ik.x > 0.0:
			var v := p[J.TGT_L + o]
			var sp := int(ik.y)
			if sp == ROOT:
				v = qg.inverse() * (v - cg) + P_WAIST
			elif sp == HEAD:
				v = qn * ((v - P_NECK) * r.head_s) + P_NECK
			elif sp == HIPS:
				v = qc.inverse() * (v - P_WAIST) + P_WAIST
			v -= Vector3(s * P_SHOULDER.x, P_SHOULDER.y, 0)
			var vl := v.length()
			v = v / vl if vl > 0.0001 else Vector3(0, -1, 0)   # a hand right on the shoulder still needs a direction
			var d := maxf(vl, 0.02)
			if d > _ARM_MAX:
				ext = minf((d - 0.022) / (_ARM_MAX - 0.022), 2.3)   # (the hand itself stays as large as it is; wide heads keep people apart, and the arms are longer for it: ElbowRoom)
				d = _ARM_MAX
			var fl := 0.4072 - acos(clampf((d * d - _S2 - 2.0 * _A) / 0.0090087, -1.0, 1.0))
			var c := cos(fl)
			var sn := sin(fl)
			# the reach of the bent arm, raised level, then swung onto the target
			var h := Vector3(s * 0.027, 0.002 - 0.06 * sn + 0.028 * c, 0.068 + 0.06 * c + 0.028 * sn).normalized()
			var a1 := Quaternion(h, v) * _FWD
			if ik.z != 0.0:
				a1 = Quaternion(v, s * ik.z) * a1
			var a2 := Quaternion(Vector3.RIGHT, fl)
			if ik.x < 0.999:
				q1 = q1.slerp(a1, ik.x)
				q2 = q2.slerp(a2, ik.x)
				ext = lerpf(1.0, ext, ik.x)
			else:
				q1 = a1
				q2 = a2
		var bo := B.UARM_L + side * 3
		if bw > 0.0:
			q1 = q1.slerp(r.from[bo], bw)
			q2 = q2.slerp(r.from[bo + 1], bw)
			ext = lerpf(ext, r.ext[side], bw)
		sk.set_bone_pose_rotation(bo, q1)
		sk.set_bone_pose_rotation(bo + 1, q2)
		var q3 := Quaternion.IDENTITY
		if full:
			var w := p[J.HND_L + o]
			q3 = Quaternion.from_euler(Vector3(-w.x, -s * w.y, s * w.z)) if w != Vector3.ZERO else Quaternion.IDENTITY
			if bw > 0.0:
				q3 = q3.slerp(r.from[bo + 2], bw)
			sk.set_bone_pose_rotation(bo + 2, q3)
		if holds:   # where the palm is (asking the skeleton in the middle of posing would leave it half updated)
			var qu := qg * q1
			var qf := qu * q2
			r.grip[side] = cg + qg * Vector3(s * P_SHOULDER.x, P_SHOULDER.y - P_WAIST.y, 0) + qu * (Vector3(s * ELBOW.x, ELBOW.y, ELBOW.z) * ext) \
				+ qf * (Vector3(s * WRIST.x, WRIST.y, WRIST.z) * ext + q3 * Vector3(s * GRIP.x, GRIP.y, GRIP.z))
		if absf(ext - r.ext[side]) > 0.004:
			r.ext[side] = ext
			sk.set_bone_pose_position(bo + 1, Vector3(s * ELBOW.x, ELBOW.y, ELBOW.z) * ext)
			sk.set_bone_pose_position(bo + 2, Vector3(s * WRIST.x, WRIST.y, WRIST.z) * ext)
	# legs
	var qi := qh.inverse()
	for side in 2:
		var s := 1.0 - 2.0 * side
		var v := p[J.FOOT_L + side * 2]
		var lg := p[J.LEG_L + side * 2]
		if r.lying:
			v.y -= THIGH + SHIN
		else:
			v = qi * (v + Vector3(s * P_THIGH.x, ANKLE, 0) - hp) - Vector3(s * P_THIGH.x, 0, 0)
		var d := v.length()
		var ex := clampf(d / 0.1076, 1.0, Tread.GIVE) if r.tread else 1.0
		d = clampf(d, 0.03, 0.1076)
		v = v.normalized()
		var kn := acos(clampf((d * d - _LEG2) / _LEGM, -1.0, 1.0))
		var h := Vector3(0, -THIGH - SHIN * cos(kn), -SHIN * sin(kn)) / d
		var q1 := Quaternion(h, v)
		if lg.z != 0.0:
			q1 = Quaternion(v, -s * lg.z) * q1
		var q2 := Quaternion(Vector3.RIGHT, kn)
		var bo := B.THIGH_L + side * 3
		if bw > 0.0 and not r.tread:
			q1 = q1.slerp(r.from[bo], bw)
			q2 = q2.slerp(r.from[bo + 1], bw)
		if absf(ex - r.lext[side]) > 0.004:
			r.lext[side] = ex
			sk.set_bone_pose_position(bo + 1, Vector3(0, -THIGH * ex, 0))
			sk.set_bone_pose_position(bo + 2, Vector3(0, -SHIN * ex, 0))
		sk.set_bone_pose_rotation(bo, q1)
		sk.set_bone_pose_rotation(bo + 1, q2)
		var q3 := Quaternion(Vector3.UP, s * lg.y) * Quaternion(Vector3.RIGHT, lg.x)
		if r.lying:
			q3 = (q1 * q2).inverse() * q3
		else:
			q3 = (qh * q1 * q2).inverse() * q3
		if bw > 0.0:
			q3 = q3.slerp(r.from[bo + 2], bw)
		sk.set_bone_pose_rotation(bo + 2, q3)
	if full:
		_face(r, p, t, lod == 0)
		if dt > 0.0:
			_soft(r, hp, hd.y + ch.y, dt)
	# things held
	for q in r.active:
		var xf: Transform3D
		if q < 2:
			var side := 1 - q   # slot 0 is the right hand
			var sp := int(p[J.IK_L + side * 5].y)
			var f := qg if sp == CHEST else (Quaternion.IDENTITY if sp == ROOT else (qg * qn if sp == HEAD else qh))
			xf = Transform3D(Basis(f * Quaternion.from_euler(p[J.ITEM_L + side])), r.grip[side])
			if r.tip_on == side and r.ids[q] == r.stick:
				# a walking stick is led by its tip: it stands where it was planted, however the hand comes down on it
				var g := r.tip.lerp(r.tip_from, bw) if bw > 0.0 and r.tip_was else r.tip
				var up := r.grip[side] - g
				if up.length_squared() > 0.0001:
					up = up.normalized()
					xf = Transform3D(Basis(Quaternion(Vector3.UP, up)), g + up * AnimsCore.STICK)
		elif q == 7:
			xf = Transform3D(Basis.from_euler(p[J.PROP_R]).scaled_local(p[J.PROP_S]), p[J.PROP_P])
		elif q == 8:
			xf = Transform3D(Basis.from_euler(p[J.PROP2_R]).scaled_local(p[J.PROP2_S]), p[J.PROP2_P])
		else:
			var lp := p[J.LOAD_P]
			var lr := Quaternion.from_euler(p[J.LOAD_R])
			match q:
				2:
					xf = Transform3D(Basis(qg * lr), (r.grip[0] + r.grip[1]) * 0.5 + qg * lp)
				3:
					var qq := qg * qn
					xf = Transform3D(Basis(qq * lr), cg + qg * (P_NECK - P_WAIST) + qq * (Vector3(0, (r.head_top - P_NECK.y) * r.head_s, -0.006) + lp))
					if r.ids[3] == "tipsy_cheeks" or r.ids[3] == "head_wrap":   # tavern: on the face, not on the crown (and a bandage round the brow)
						xf.origin = cg + qg * (P_NECK - P_WAIST)
				4:
					xf = Transform3D(Basis(qg * lr), cg + qg * (Vector3(0, 0.23, -0.085) - P_WAIST + lp))
				5:
					xf = Transform3D(Basis(qg * lr), cg + qg * (Vector3(-0.118, 0.326, 0) - P_WAIST + lp))
				_:
					xf = Transform3D(Basis(qh * lr), hp + qh * (Vector3(0, 0.03, 0.09) + lp))
		if r.sways and q < 6 and lod == 0:
			xf = Heft.hung(r, q, xf)
		r.nodes[q].transform = xf

## Eases the gaze towards a point of the world.
static func _look(r: Rig, hd: Vector3, body_yaw: float, dt: float) -> void:
	var want := Vector2.ZERO
	var slow := 6.0
	var turn := 0.0
	if r.look_on and not r.lying:
		var d := r.look_at - r.root.position
		d = d.rotated(Vector3.UP, -r.root.rotation.y)
		d.y -= 0.42 * r.root.scale.y
		var way := atan2(d.x, d.z)
		if r.look_by == 3:   # (Heed: each as quick as they are, and the shoulders after the head)
			slow = 3.2 + 2.8 * r.rnd(8)
			turn = clampf(way * 0.45, -0.6, 0.6) if absf(way) > 0.2 else 0.0
		want.x = clampf(wrapf(way - body_yaw, -PI, PI), -1.15, 1.15) - hd.y
		want.y = clampf(-atan2(d.y, maxf(0.05, Vector2(d.x, d.z).length())), -0.75, 0.55) - hd.x * 0.6
	r.look = r.look.lerp(want, 1.0 - exp(-dt * slow) if dt > 0.0 else 1.0)
	if r.sh != 0.0 or turn != 0.0:
		r.sh = lerpf(r.sh, turn, 1.0 - exp(-dt * 1.8))
		if absf(r.sh) < 0.002 and turn == 0.0:
			r.sh = 0.0

static func _face(r: Rig, p: PackedVector3Array, t: float, blinks: bool) -> void:
	var sk := r.skel
	var f := p[J.FACE]
	var e := p[J.EXPR]
	# blinking, each person in their own time
	var per := r.blink
	var clock := t + 0.6 + per * 0.37
	var b := fposmod(clock, per)
	var lid := clampf(f.x, 0.0, 1.0)
	if blinks and b < 0.46:
		# Close quickly, open more slowly. Occasionally follow with a lighter blink.
		lid = maxf(lid, hill(b, 0.0, 0.055, 0.082, 0.2))
		if b > 0.24 and r.rnd(int(clock / per) + 982) < 0.18:
			lid = maxf(lid, 0.84 * hill(b, 0.24, 0.29, 0.31, 0.46))
	var joy := 1 if e.y > 0.5 and f.x > 0.5 else 0
	# Compress the entire painted eye together. At contact tuck it inside
	# the head and show only the curved lash, even in a three-quarter view.
	var shut := lid >= 0.84
	if absf(lid - r.lid) > 0.02 or shut != (r.lid >= 0.84) or joy != r.joy:
		r.lid = lid
		sk.set_bone_pose_scale(B.EYES, Vector3(1, 1.0 - 0.96 * lid, 0.5 if shut else 1.0))
		sk.set_bone_pose_scale(B.LID, Vector3(1, 0.6 + 0.4 * smoothstep(0.84, 1.0, lid), 1.0 if shut else 0.5))
		if joy != r.joy:
			r.joy = joy
			sk.set_bone_pose_rotation(B.LID, Quaternion(Vector3.UP, PI * joy))
	if e.x != r.mouth:
		r.mouth = e.x
		sk.set_bone_pose_rotation(B.MOUTH, Quaternion(Vector3.UP, MOUTH_STEP * roundf(e.x)))
	var gape := 0.35 + 0.85 * f.y if e.x > 1.5 and e.x < 3.5 or e.x > 4.5 else 1.0
	if absf(gape - r.gape) > 0.03:
		r.gape = gape
		sk.set_bone_pose_scale(B.MOUTH, Vector3(1, gape, 1))
	var bw := Vector2(f.z, e.z)
	if bw != r.brow:
		r.brow = bw
		sk.set_bone_pose_position(B.BROW_L, P_BROW - P_NECK + Vector3(0, bw.x * 0.007, 0))
		sk.set_bone_pose_position(B.BROW_R, Vector3(-P_BROW.x, P_BROW.y, P_BROW.z) - P_NECK + Vector3(0, bw.x * 0.007, 0))
		sk.set_bone_pose_rotation(B.BROW_L, Quaternion(Vector3.BACK, -bw.y * 0.32))
		sk.set_bone_pose_rotation(B.BROW_R, Quaternion(Vector3.BACK, bw.y * 0.32))

## What hangs loose comes after the body, on one spring for each person: the tails of headcloths and sashes, plaits, a fall down the
## back, hems, and a little the earrings and the knot of the hair. They are left behind when somebody sets off or turns, go on a
## little when they stop, and come back. sa: how far back, to the own left, and round with the turn. None may swing into the nape,
## the back or the belly, so each has its own limits.
static func _soft(r: Rig, hp: Vector3, yaw: float, dt: float) -> void:
	var h := minf(dt, 0.05)
	var jolt := hp - r.s_hip
	r.s_hip = hp
	var turn := wrapf(yaw - r.s_yaw, -PI, PI)
	r.s_yaw = yaw
	var way := r.root.rotation.y
	var about := angle_difference(r.s_root, way)
	r.s_root = way
	about = clampf(about, -0.3, 0.3) if absf(about) < 1.2 else 0.0   # (more than that at once: set down somewhere else)
	var quick := clampf(r.vel - r.s_vel, -0.4, 0.4)
	r.s_vel = r.vel
	r.sv += (Vector3(r.vel * 0.45, 0, 0) - r.sa) * (110.0 * h) - r.sv * minf(1.0, 7.0 * h) \
		+ Vector3(-jolt.y * 95.0 + jolt.z * 60.0 + quick * 4.5, jolt.x * 60.0 - about * r.vel * 6.0, (turn + about) * 4.5)
	r.sa = (r.sa + r.sv * h).clamp(SOFT_MIN, SOFT_MAX)
	var s := r.sa
	var q := Quaternion.from_euler(Vector3(maxf(s.x, -0.1), 0, clampf(s.y + s.z, -0.7, 0.7)))
	r.skel.set_bone_pose_rotation(B.SOFT_H, q)
	r.skel.set_bone_pose_rotation(B.SOFT_B, q)
	r.skel.set_bone_pose_rotation(B.SOFT_F, Quaternion.from_euler(Vector3(minf(s.x * 0.5, 0.12), 0, clampf((s.y - s.z) * 0.8, -0.6, 0.6))))
	if not Prefs.low:
		r.skel.set_bone_pose_rotation(B.SOFT_E, Quaternion.from_euler(Vector3(clampf(s.x * 1.1, -0.5, 0.6), clampf(s.z * -0.5, -0.35, 0.35), s.y)))

const SOFT_MIN := Vector3(-0.7, -0.7, -0.8)
const SOFT_MAX := Vector3(0.9, 0.7, 0.8)
