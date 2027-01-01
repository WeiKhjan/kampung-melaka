class_name Soles
extends MultiMeshInstance3D
## The soft shade under everybody who stands on something: villagers, guests, raiders, the animals. The sun gives a shadow only
## where it shines: in the rain, under a roof and at dusk people had none and seemed to float. One draw for all of them, one patch
## each: under a person two small spots that go with the feet and fade as a foot is lifted, and a wide faint one under the body
## (shaders/soles.gdshader). Whoever is small in the picture, and everybody on Saver, has only the wide one.
## It lies on what they stand on, since it goes by where they are drawn: a deck, a bridge, stairs, the bed of the shallows; on a
## slope it leans with the land. Who stands on nothing (on an elephant, in the air) or lies in bed has none.

const MOST := 256
const WIDE := 0.5            # the patch, in the measure of the figure
const AGAIN := 0.25          # seconds until it is looked at anew who is in the picture, and how the land lies there
const PART := 24             # so many are looked at in one frame
const FEET := 46.0           # pixels: whoever is taller than this has feet
const J := Anim.J

var g: Game
var near: Array[Node3D] = []             # everybody in the picture who stands on something
var lean: PackedVector3Array = []        # how the land rises under each of them, to the east and to the south (x, z); y: how much higher the boards are
var lies: PackedVector3Array = []        # checks: where each patch was laid...
var firm: PackedFloat32Array = []        # ...and how dark: under the body and under the firmer foot
var _till := 0.0
var _line: Array[Node] = []              # who is still to be looked at in this round, and what has been found
var _next: Array[Node3D] = []
var _lean: PackedVector3Array = []

func _init(of: Agents) -> void:
	g = of.g
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.use_colors = true
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/soles.gdshader")
	mat.render_priority = -1
	var patch := PlaneMesh.new()
	patch.size = Vector2(WIDE, WIDE)
	patch.material = mat
	mm.mesh = patch
	mm.instance_count = MOST
	mm.visible_instance_count = 0
	multimesh = mm
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	custom_aabb = AABB(Vector3(-2, -0.5, -2), Vector3(Terrain.N + 4, 3.0, Terrain.N + 4))
	top_level = true
	process_priority = 91   # when all have moved

func _process(dt: float) -> void:
	tick(dt)

func tick(dt: float) -> void:
	var rig: CamRig = g.agents.rig
	if rig == null or rig.cam == null or rig.zoom >= CamRig.FAR:
		visible = false
		near.clear()
		_line.clear()
		_till = 0.0
		return
	_till -= dt
	if _line.is_empty() and _till <= 0.0:
		_till = AGAIN
		_line = get_tree().get_nodes_in_group(&"afoot")
		_next.clear()
		_lean.clear()
	if not _line.is_empty():
		_who(rig, PART if not near.is_empty() else _line.size())   # (a few in every frame; all at once when nobody has one yet)
	var fade := 1.0 - smoothstep(8.0, CamRig.FAR, rig.zoom)
	var px := 0.55 * float(rig.cam.get_window().size.y) / rig.cam.size
	var saver := Prefs.low
	var mm := multimesh
	var n := 0
	lies.resize(near.size())
	firm.resize(near.size())
	for k in near.size():
		var one: Variant = near[k]
		firm[k] = 0.0
		if not is_instance_valid(one):   # (gone since)
			continue
		var who: Node3D = one
		if not who.is_visible_in_tree():
			continue
		var gt := who.global_transform
		var z := gt.basis.z
		var y := gt.basis.y
		var s := y.length()
		var ln := sqrt(z.x * z.x + z.z * z.z)
		if ln < 0.2 * s or absf(y.y) < 0.7 * s:   # (thrown over, on its side)
			continue
		var cs := z.z / ln
		var sn := z.x / ln
		var w := Vector2(s, s)
		var dark := fade
		var cus := Color(0.045, 0.012, -0.045, 0.012)
		var up := Color(0, 0, dark, 1)
		var r: Anim.Rig = who.get_meta(&"rig") if who.has_meta(&"rig") else null
		if r == null:
			w *= who.get_meta(&"shade_size")
		elif r.lying:
			continue
		elif r.sit >= 0 or r.spec.get("seated", false):
			w *= 1.15
		elif not saver and px * s > FEET and not r.p.is_empty():
			var a := r.p[J.FOOT_L]
			var b := r.p[J.FOOT_R]
			cus = Color(0.045 + a.x, a.z + 0.012, b.x - 0.045, b.z + 0.012)
			up.r = fade * (1.0 - 0.9 * smoothstep(0.0, 0.05, a.y))
			up.g = fade * (1.0 - 0.9 * smoothstep(0.0, 0.05, b.y))
			var hop := minf(a.y, b.y)
			if hop > 0.03:   # both in the air
				up.b *= 1.0 - 0.7 * smoothstep(0.03, 0.12, hop)
		var l := lean[k]
		mm.set_instance_transform(n, Transform3D(Vector3(cs * w.x, (cs * l.x - sn * l.z) * w.x, -sn * w.x), Vector3.UP, Vector3(sn * w.y, (sn * l.x + cs * l.z) * w.y, cs * w.y), gt.origin + Vector3(0, 0.004 + l.y, 0)))
		mm.set_instance_custom_data(n, cus)
		mm.set_instance_color(n, up)
		lies[k] = gt.origin
		firm[k] = maxf(up.b, maxf(up.r, up.g))
		n += 1
		if n >= MOST:
			break
	mm.visible_instance_count = n
	visible = n > 0

## Everybody in the picture, and what they stand on.
func _who(rig: CamRig, most: int) -> void:
	var sz := rig.vp_size()
	var xf := rig.cam.global_transform
	var high := rig.cam.size * 0.5 + 0.8
	var wide := rig.cam.size * 0.5 * sz.x / maxf(1.0, sz.y) + 0.8
	var ag: Agents = g.agents
	var land := g.terrain
	var here := get_viewport()
	for k in mini(most, _line.size()):
		var one: Variant = _line.pop_back()
		if not is_instance_valid(one):
			continue
		var who: Node3D = one
		var at := who.global_position
		var d := at - xf.origin
		if ((d.length_squared() > 196.0 or not Eyes.sees(at, 0.8)) if Eyes.on else (absf(d.dot(xf.basis.x)) > wide or absf(d.dot(xf.basis.y)) > high)) or not who.is_visible_in_tree() or who.is_queued_for_deletion() or who.get_viewport() != here:
			continue
		var p := Vector2(at.x, at.z)
		var y := ag.ground_y(p)
		if y == Terrain.BOAT_Y:
			continue
		var tilt := Vector2.ZERO
		var up := 0.0
		if absf(at.y - y) < 0.06:
			if y > 0.01 and y - land.height(at.x, at.z) > 0.05:   # (the planks of a bridge lie this much higher than one walks)
				up = 0.016
			tilt = Vector2(land.walk_y(at.x + 0.1, at.z) - y, land.walk_y(at.x, at.z + 0.1) - y) * 10.0
			if absf(tilt.x) > 0.7 or absf(tilt.y) > 0.7:   # (the edge of a bank)
				tilt = Vector2.ZERO
		elif at.y > y and not g.occ.has(Vector2i(p.floor())) and ag.pier_at(p) == null and (at.y > y + 0.2 or land.tile(int(p.x), int(p.y)) == Terrain.WATER):
			continue   # (carried, riding, in the air, in a boat: what is under them there is narrower than a shade)
		if _next.size() < MOST:
			_next.append(who)
			_lean.append(Vector3(tilt.x, up, tilt.y))
	if _line.is_empty():
		near = _next
		lean = _lean
		_next = []
		_lean = PackedVector3Array()
