class_name WoodScene
extends RefCounted
## What moves at the Carpenters' Shed and the Charcoal Mound as a batch goes through (Bld.prog 0..1), so that what
## lies there follows what the workers are doing (their routines take the same steps: Life.STAGES, Life.WORK).
##
##   Shed    split   the log on the ground opens a little more with every round of the maul, the two wedges sink;
##                   half way through the batch it cracks and the halves fall apart, split faces up
##           dress   the near half is dressed; before the end it lies there as a squared timber. Then the next log.
##   Mound   stack   billets are stood against the mound's foot, one after another
##           tend    fresh earth is thrown over them and beaten down; the mound smokes while the batch burns
##           draw    the earth is opened, the charcoal lies raked out before the mouth and goes into the baskets
##
## The pieces hang on the building's own node (as its pile and its smoke do), so they move, turn and go with it. They
## are a handful of small meshes, each made once and shared. The smoke is one more column of the kitchen-smoke kind
## (fx_smoke): thick while a batch burns and there is somebody to tend it, thin while it only smoulders (at night:
## a mound is not put out when the workers go home), none at a mound that nobody works. On Saver there is no smoke
## and no steam, as at every other building.
##
## Sounds on the moment: the crack as the log opens; the hiss as the mound is opened and the charcoal is quenched.

const NAME := "WoodScene"
const GAP := 0.2              # how far the log is opened (radians each half) before it cracks
const STEPS := 5.0            # it opens in this many small steps, about one to a blow
const CRACK := 0.5            # the point of the batch at which it does
const FALL := 0.07            # the halves take this much of the batch to fall
const SQUARED := 0.82         # from here the near half is a squared timber
const S_STACK := 0.25         # the mound: stacked up to here ...
const S_TEND := 0.75          # ... burning up to here, then drawn (Life.STAGES says the same)
const COVER := 0.1           # the fresh earth takes this much of the batch to come up, and to be opened again

static var _column: ArrayMesh

## The pieces of one building: made when first asked for (and again after its node has been made anew).
static func parts(b: Game.Bld) -> Dictionary:
	if b.node.has_meta(NAME):
		return b.node.get_meta(NAME)
	var d := {"was": b.prog, "amount": 0.0}
	var root := Node3D.new()
	root.name = NAME
	b.node.add_child(root)
	d["root"] = root
	if b.id == "bangsal":
		for k in 2:
			d["half%d" % k] = _piece(root, "wood_half")
			d["wedge%d" % k] = _piece(root, "wood_wedge")
	else:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = Models.mesh("busut_billet")
		mm.instance_count = ModelsWood.BILLETS
		for k in ModelsWood.BILLETS:
			mm.set_instance_transform(k, billet_at(k))
		mm.visible_instance_count = 0
		var ring := MultiMeshInstance3D.new()
		ring.multimesh = mm
		root.add_child(ring)
		d["ring"] = ring
		d["skirt"] = _piece(root, "busut_skirt")
		(d["skirt"] as MeshInstance3D).position = ModelsWood.DOME
		d["coal"] = _piece(root, "busut_coal")
		(d["coal"] as MeshInstance3D).position = apron()
		if not Prefs.low:
			var mat := ShaderMaterial.new()
			mat.shader = load("res://shaders/fx_smoke.gdshader")
			mat.set_shader_parameter("amount", 0.0)
			var smoke := MeshInstance3D.new()
			smoke.mesh = _puffs(mat)
			smoke.position = Vector3(ModelsWood.DOME.x, ModelsWood.DOME_H - 0.04, ModelsWood.DOME.z)
			smoke.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			root.add_child(smoke)
			d["smoke"] = smoke
			d["smoke_mat"] = mat
	b.node.set_meta(NAME, d)
	return d

static func _piece(root: Node3D, id: String) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = Models.mesh(id)
	root.add_child(mi)
	return mi

## Where billet k of the ring stands, leaning on the mound (in the building's own frame).
static func billet_at(k: int) -> Transform3D:
	var a := lerpf(ModelsWood.RING_FROM, ModelsWood.RING_TO, (k + 0.5) / ModelsWood.BILLETS)
	var out := Vector3(cos(a), 0, sin(a))
	var foot := ModelsWood.DOME + out * (ModelsWood.DOME_R + 0.085)
	# it leans in toward the mound: its own up axis tips toward the middle
	var up := (Vector3.UP * 0.93 - out * 0.37).normalized()
	var side := up.cross(out).normalized()
	return Transform3D(Basis(side, up, side.cross(up)).rotated(up, k * 1.3), foot)

## The middle of the charcoal that has been drawn out, before the mouth.
static func apron() -> Vector3:
	return ModelsWood.DOME + Vector3(cos(ModelsWood.MOUTH), 0, sin(ModelsWood.MOUTH)) * (ModelsWood.DOME_R + 0.22)

## How far the log is open at this point of the batch: in small steps, as the wedges are driven.
static func gap_at(p: float) -> float:
	if p <= 0.0:
		return 0.0
	var u := clampf(p / CRACK, 0.0, 1.0) * STEPS
	var k := minf(floorf(u), STEPS - 1.0)
	return GAP * (k + smoothstep(0.6, 1.0, u - k)) / STEPS

## How many billets stand at this point of the batch.
static func billets_at(p: float) -> int:
	if p <= 0.0 or p >= S_STACK + COVER:
		return 0
	return clampi(ceili(ModelsWood.BILLETS * p / S_STACK), 0, ModelsWood.BILLETS)

## How far the fresh earth is up over the billets (0..1).
static func cover_at(p: float) -> float:
	return smoothstep(S_STACK, S_STACK + COVER, p) * (1.0 - smoothstep(S_TEND, S_TEND + COVER, p)) if p > 0.0 else 0.0

## How much charcoal lies before the mouth (0..1).
static func coal_at(p: float) -> float:
	return smoothstep(S_TEND, S_TEND + 0.06, p) * (1.0 - 0.9 * smoothstep(S_TEND + 0.08, 1.0, p)) if p > 0.0 else 0.0

## Is the batch burning (the time between the covering and the opening)?
static func burning(p: float) -> bool:
	return p >= S_STACK and p < S_TEND

## How thick the smoke of a mound is just now (0..1): see the head of this file.
static func smoke_of(g: Game, b: Game.Bld) -> float:
	if b.workers <= 0 and b.prog <= 0.0:
		return 0.0
	var at_work := b.eff > 0.0 and b.idle_reason == ""
	if burning(b.prog):
		return 0.85 if at_work else 0.4
	return 0.3 if b.prog > 0.0 or g.sky.is_night() else 0.16

## Once every step of the game, for every building of the wood chain (Game._tick).
static func update(g: Game, b: Game.Bld, dt: float) -> void:
	if b.node == null or not is_instance_valid(b.node):
		return
	var d := parts(b)
	var p := b.prog
	var was: float = d["was"]
	d["was"] = p
	if b.id == "bangsal":
		_shed(d, p)
		if was < CRACK and p >= CRACK and was > 0.0:
			g.sound.emit("wood_crack", b.center())
		return
	(d["ring"] as MultiMeshInstance3D).multimesh.visible_instance_count = billets_at(p)
	var skirt: MeshInstance3D = d["skirt"]
	var cover := cover_at(p)
	skirt.visible = cover > 0.02
	skirt.scale = Vector3(1.0, maxf(cover, 0.02), 1.0)
	var coal: MeshInstance3D = d["coal"]
	var heap := coal_at(p)
	coal.visible = heap > 0.03
	coal.scale = Vector3.ONE * maxf(0.03, 0.45 + 0.55 * heap)
	if was < S_TEND and p >= S_TEND and was > 0.0:
		g.sound.emit("quench", b.center())
		if not Prefs.low:
			_steam(b)
	if d.has("smoke_mat"):
		var mat: ShaderMaterial = d["smoke_mat"]
		var amount: float = move_toward(d["amount"], smoke_of(g, b), dt * 0.25)
		d["amount"] = amount
		mat.set_shader_parameter("amount", amount)
		if Fx._smoke != null:   # the colour of the hour, as the kitchen smoke has it
			var tint = Fx._smoke.get_shader_parameter("tint")
			if tint != null:
				mat.set_shader_parameter("tint", (tint as Vector3) * (0.78 if burning(p) else 0.9))

static func _shed(d: Dictionary, p: float) -> void:
	var at := ModelsWood.LOG
	var r := ModelsWood.LOG_R
	var gap := gap_at(p)
	var fall := smoothstep(CRACK, CRACK + FALL, p)
	for k in 2:
		var s := 1.0 - 2.0 * k   # 0: the half toward the yard's front, 1: the one at the worker's feet
		var half: MeshInstance3D = d["half%d" % k]
		var want := "wood_beam" if k == 1 and p >= SQUARED else "wood_half"
		if half.get_meta(&"is", "wood_half") != want:
			half.set_meta(&"is", want)
			half.mesh = Models.mesh(want)
		var wedge: MeshInstance3D = d["wedge%d" % k]
		if fall <= 0.0:
			half.transform = Transform3D(Basis.IDENTITY, at) * AnimsWood.half_at(s, gap)
			wedge.transform = Transform3D(Basis.IDENTITY, at + Vector3(s * ModelsWood.WEDGE_X, AnimsWood.wedge_y(gap), 0))
		else:
			var turn := Basis(Vector3.RIGHT, -s * (PI * 0.5 - GAP) * (1.0 - fall))
			var from := Vector3(0, r * cos(GAP), s * r * sin(GAP))
			var to := Vector3(0, 0.074 if want == "wood_beam" else r, s * ModelsWood.LOG_APART)
			half.transform = Transform3D(turn, at + from.lerp(to, fall) + Vector3(0, 0.03 * sin(PI * fall), 0))
			# the wedges drop out and lie where they fell
			wedge.transform = Transform3D(Basis.from_euler(Vector3(1.45 * fall, 0.6 * s * fall, 0)), at + Vector3(s * (ModelsWood.WEDGE_X + 0.04 * fall), lerpf(AnimsWood.wedge_y(GAP), 0.02, fall), 0.03 * s * fall))

## One white puff where the water meets the charcoal.
static func _steam(b: Game.Bld) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = Anim.item("steam")
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.position = apron() + Vector3(0, 0.1, 0)
	mi.scale = Vector3.ONE * 1.5
	b.node.add_child(mi)
	var tw := mi.create_tween()
	tw.set_parallel(true)
	tw.tween_property(mi, "position:y", 0.75, 1.6).set_ease(Tween.EASE_OUT)
	tw.tween_property(mi, "scale", Vector3.ONE * 5.0, 1.6).set_ease(Tween.EASE_OUT)
	tw.chain().tween_property(mi, "scale", Vector3.ONE * 0.01, 0.5)
	tw.chain().tween_callback(mi.queue_free)

## Nine puffs for fx_smoke, all at the origin (as Fx makes its column), with this building's own material.
static func _puffs(mat: ShaderMaterial) -> ArrayMesh:
	var at := PackedVector3Array()
	var sz := PackedFloat32Array()
	for k in 9:
		at.append(Vector3.ZERO)
		sz.append(0.34 + 0.07 * (k % 3))
	return Fx._puffs(at, sz, mat, AABB(Vector3(-0.6, -0.3, -1.2), Vector3(2.4, 2.8, 1.8)))
