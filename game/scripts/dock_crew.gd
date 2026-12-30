class_name DockCrew
extends Node3D
## Two visiting porters on the pelabuhan pier. Purely visual, outside the
## population, pathfinding and stock systems. The ship owns their visit.
const STEP := 4.6
const TURN := 0.85
const HALF := STEP + TURN
const GAP := 0.335
const QUAY := 2.21
const SEA := 4.04
const PIER := Vector3(1.45, 0.172, 0)

var porters: Array[Node3D] = []
var pole: MeshInstance3D
var crate: MeshInstance3D
var in_view := VisibleOnScreenNotifier3D.new()

func setup() -> void:
	in_view.aabb = AABB(PIER + Vector3(-0.46, -0.1, 1.55), Vector3(0.92, 1, 3.15))
	add_child(in_view)
	for v in [3, 5]:
		var n := Chars.make("cina", v)
		Chars.set_seed(n, 0)   # the same step and update cadence for both hands
		porters.append(n)
		add_child(n)
	var b := MB.new()
	b.tube(PackedVector3Array([Vector3(0, 0, -0.54), Vector3(0, 0, 0.54)]), 0.013, Chars.CANE, MB.WOOD, 8)
	for z: float in [-0.49, -0.25, 0.0, 0.25, 0.49]:
		b.torus(0.013, 0.002, 0, 0, z, Chars.TIMBER, MB.WOOD, 8, 3, Vector3(PI * 0.5, 0, 0))
	pole = b.instance()
	add_child(pole)
	crate = _cargo()
	pole.add_child(crate)
	advance(0.0)

# Always sample both hands on the same frames, including when only one actor
# is in the picture. Independent pose skipping would put them out of step.
func advance(t: float, lod := 0) -> void:
	var phase := fposmod(t, HALF * 2)
	var inbound := phase < HALF
	var k := fposmod(phase, HALF)
	# Ramp the walking speed down before pivoting together at each end.
	var u := clampf(k / STEP, 0.0, 1.0)
	var travel := lerpf(u, smoothstep(0.0, 1.0, u), 0.52)
	var z := lerpf(SEA, QUAY, travel if inbound else 1.0 - travel)
	var pivot := smoothstep(STEP, HALF, k)
	var yaw := -PI * (1.0 - pivot if inbound else pivot)
	var side := cos(yaw)
	for i in 2:
		var n := porters[i]
		n.position = PIER + Vector3(0, 0, z + GAP * (2 * i - 1))
		n.rotation.y = yaw
		Chars.set_cue(n, Vector3(side, 0, 0))
		Chars.pose_lod(n, "carry_pair", t, mini(lod, 1) if k >= STEP else lod)
	# The arms share a gait. The pole runs through both palms and the ropes
	# stay centred between the two shoulders as the workers turn.
	var rig: Anim.Rig = porters[0].get_meta(&"rig")
	var hand := rig.skel.get_bone_global_pose(Anim.B.HAND_R if side >= 0 else Anim.B.HAND_L)
	var palm := porters[0].transform * (hand * Vector3(-Anim.GRIP.x if side >= 0 else Anim.GRIP.x, Anim.GRIP.y, Anim.GRIP.z))
	pole.position = Vector3(palm.x, palm.y, z)
	crate.rotation.x = 0.045 * sin(rig.ph * TAU - 0.45)
	crate.rotation.z = 0.028 * cos(rig.ph * TAU)

static func _cargo() -> MeshInstance3D:
	var b := MB.new()
	var rope := MB.C("63442c")
	var wood := MB.C("c58950")
	for i in 5:
		b.box(0.182, 0.168, 0.046, 0, -0.272, (i - 2) * 0.047, wood.darkened(0.065 * (i % 2)), MB.WOOD)
	for side: float in [-1, 1]:
		var z := side * 0.078
		b.box(0.19, 0.178, 0.012, 0, -0.277, z, rope)
		# A V sling from each binding to the bamboo pole.
		b.tube(PackedVector3Array([Vector3(-0.09, -0.102, z), Vector3(-0.012, 0.01, z), Vector3(0.012, 0.01, z), Vector3(0.09, -0.102, z)]), 0.005, Chars.CANE.darkened(0.28), MB.ROPE, 5)
		b.torus(0.015, 0.005, 0, 0, z, rope, MB.ROPE, 7, 4, Vector3(PI * 0.5, 0, 0))
		b.box(0.19, 0.012, 0.238, 0, -0.19 + side * 0.052, 0, rope)
		var diamond := Vector3(PI * 0.25, 0, 0)
		b.box(0.005, 0.056, 0.056, side * 0.092, -0.215, 0, Chars.JASMINE, MB.COTTON, diamond)
		b.box(0.006, 0.031, 0.031, side * 0.094, -0.2025, 0, MB.C("ad3b25"), MB.COTTON, diamond)
	return b.instance()
