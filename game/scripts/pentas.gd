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
	for n in players:
		Chars.pose_lod(n, dance, t, lod)

func tick(dt: float, zoom: float) -> void:
	# A close-up is on its own clock while the kampung is paused.
	if watching or dt <= 0.0:
		return
	elapsed += dt
	if in_view.is_on_screen():
		advance(elapsed, 2 if zoom > 24.0 else (1 if zoom > 13.0 else 0))

func begin_closeup() -> void:
	watching = true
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
