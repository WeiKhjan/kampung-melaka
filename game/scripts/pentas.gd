class_name Pentas
extends Node3D
## Two visiting players at the front of a completed Pentas Kecil. The stage
## owns them, so they leave with it and never occupy beds or worker slots.
const CAST := {
	"raya": ["petani", 3, 3],
	"cny": ["cina", 4, 4],
	"deepavali": ["india", 3, 4],
	"kaamatan": ["kadazan", 4, 4],
	"gawai": ["iban", 3, 4],
}

var programme := ""
var dance := ""
var players: Array[Node3D] = []
var elapsed := 0.0
var in_view := VisibleOnScreenNotifier3D.new()
var watching := false
var _contacts: MultiMesh

static func scheduled(feast: String, hour: float) -> String:
	if hour < 0.12 or hour >= 0.62:
		return ""
	if feast in ["chapgoh", "autumn"]:
		return "cny"
	return feast if CAST.has(feast) else ""

func setup(id: String) -> void:
	programme = id
	dance = "pentas_" + id
	in_view.aabb = AABB(Vector3(0.17, 0.17, 0.95), Vector3(1.66, 0.88, 0.65))
	add_child(in_view)
	var pair: Array = CAST[id]
	for i in 2:
		var n := Chars.make(pair[0] + ("_f" if i else ""), pair[i + 1])
		Chars.set_seed(n, 0)
		Chars.set_cue(n, Vector3(i, 0, 0))
		if i:
			(n.get_meta(&"rig") as Anim.Rig).blink = 4.1
			if id == "raya":
				Chars.set_item(n, "l", "none")
				Chars.set_item(n, "r", "joget_silk")
		n.position = Vector3(0.61 if i == 0 else 1.39, 0.202, 1.255)
		n.rotation.y = 0.22 if i == 0 else -0.22
		add_child(n)
		players.append(n)
	advance(0.0)

func advance(t: float, lod := 0) -> void:
	elapsed = t
	for i in players.size():
		var n := players[i]
		Chars.pose_lod(n, dance, t, lod)
		if _contacts != null:
			_ground_steps(i, n)

# Follow the same ankle targets as the leg solver. The broad shade stays
# under the dancer while the small contact at each sole lifts away.
func _ground_steps(i: int, n: Node3D) -> void:
	var rig: Anim.Rig = n.get_meta(&"rig")
	var p := rig.p
	var body := Vector3(p[Anim.J.HIPS].x, 0.004, 0)
	_contacts.set_instance_transform(i * 3, n.transform * Transform3D(Basis.from_scale(Vector3(0.84, 1, 0.58)), body))
	for side in 2:
		var foot := p[Anim.J.FOOT_L + side * 2]
		var size := 1.0 - 0.98 * smoothstep(0.0, 0.05, foot.y)
		foot.x += Anim.P_THIGH.x if side == Anim.L else -Anim.P_THIGH.x
		foot.y = body.y
		foot.z += 0.012
		var scale3 := Vector3(0.32 * size, 1, 0.48 * size)
		_contacts.set_instance_transform(i * 3 + 1 + side, n.transform * Transform3D(Basis.from_scale(scale3), foot))

func tick(dt: float, zoom: float) -> void:
	# A close-up is on its own clock while the kampung is paused.
	if watching or dt <= 0.0:
		return
	elapsed += dt
	if in_view.is_on_screen():
		advance(elapsed, 2 if zoom > 24.0 else (1 if zoom > 13.0 else 0))

func begin_closeup() -> void:
	if watching:
		return
	watching = true
	var shade = Later.of("agents").foot_shadows(3 * players.size())
	_contacts = shade.multimesh
	for n in players:
		n.remove_from_group(&"afoot")   # (from here on their shade is this one)
	add_child(shade)
	advance(0.0)
	if Prefs.low:
		return
	# Let the footlights reach faces even with a tree shading the stage.
	var fill := OmniLight3D.new()
	fill.shadow_enabled = false
	fill.light_color = Color(1.0, 0.82, 0.64)
	fill.omni_range = 1.7
	fill.omni_attenuation = 0.8
	fill.light_energy = 0.72
	fill.position = Vector3(1.0, 0.93, 2.04)
	add_child(fill)
	# Short-range bounce follows the paper shell or wick through the bow.
	# Parenting it to the prop also keeps it in step on a rotated stage.
	if programme in ["cny", "deepavali"]:
		var paper := programme == "cny"
		for n in players:
			var rig: Anim.Rig = n.get_meta(&"rig")
			var glow := OmniLight3D.new()
			glow.shadow_enabled = false
			glow.light_color = Color(1.0, 0.35, 0.13) if paper else Color(1.0, 0.62, 0.23)
			glow.omni_range = 0.39 if paper else 0.31
			glow.omni_attenuation = 1.25
			glow.light_specular = 0.1
			glow.light_energy = 0.28 if paper else 0.17
			glow.position = AnimsPentas.PAPER_CENTER if paper else AnimsPentas.WICK_BASE + Vector3.UP * 0.024
			rig.nodes[7].add_child(glow)

# Keep both faces in the frame on wide and upright phones. An orthographic
# near plane just in front of the steps keeps neighbouring roofs out.
func frame(cam: Camera3D, aspect: float) -> void:
	var drift := sin(elapsed * 0.46)
	var at := global_transform * Vector3(1.0, 0.55, 1.21)
	var dir := global_basis * Vector3(0.18 * drift, 0.216, 1.0).normalized()
	cam.size = maxf(1.04, 1.83 / aspect)
	cam.near = 89.36
	cam.global_position = at + dir * 90.0
	cam.look_at(at, Vector3.UP)
