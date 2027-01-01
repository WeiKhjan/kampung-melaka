class_name Cat
extends RefCounted
## The village cat, small and low-poly: body, head, tail and two pairs of legs, so that it can walk, sit and flick its tail.

const COATS := [[Color(0.93, 0.6, 0.28), Color(0.99, 0.95, 0.88)], [Color(0.32, 0.3, 0.3), Color(0.95, 0.94, 0.92)], [Color(0.86, 0.82, 0.74), Color(0.99, 0.97, 0.93)]]
static var _mesh := {}

static func _parts(k: int) -> Dictionary:
	if _mesh.has(k):
		return _mesh[k]
	var c: Color = COATS[k][0]
	var w: Color = COATS[k][1]
	var d := c.darkened(0.25)
	var b := MB.new()
	var from := 0   # (the coat lies from the nose to the tail: Coat)
	from = b.mark()
	b.sph(0.036, 0, 0, 0, c, MB.FUR, Vector3(0.92, 0.95, 1.9), 10, 7)
	Coat.lay(b, from, 4.5)
	from = b.mark()
	b.sph(0.028, 0, -0.008, 0.04, w, MB.FUR, Vector3(0.9, 1.0, 0.9), 8, 6)
	Coat.lay(b, from, 4.5)
	for q in 3:
		from = b.mark()
		b.torus(0.0345 - 0.0025 * absf(q - 1), 0.003, 0, 0.002, -0.034 + q * 0.026, d, MB.FUR, 9, 3, Vector3(PI * 0.5, 0, 0), PI)
		b.pattern(from, 4.5, true)
	var body := b.build()
	b = MB.new()
	from = b.mark()
	b.sph(0.034, 0, 0, 0, c, MB.FUR, Vector3(1.12, 0.94, 0.95), 11, 8)
	Coat.lay(b, from, 4.5)
	from = b.mark()
	b.sph(0.015, 0, -0.01, 0.028, w, MB.FUR, Vector3(1.3, 0.8, 0.7), 7, 5)
	Coat.lay(b, from, 4.5)
	b.sph(0.0045, 0, -0.004, 0.0385, Color(0.9, 0.45, 0.45), MB.COL, Vector3.ONE, 5, 3)
	for s: float in [-1.0, 1.0]:
		from = b.mark()
		b.cyl(0.0, 0.014, 0.03, s * 0.022, 0.023, 0, c, MB.FUR, 5, Vector3(0, 0, -s * 0.25))
		b.pattern(from, 4.5)
		b.sph(0.0068, s * 0.0155, 0.006, 0.0295, Color(0.08, 0.08, 0.08), MB.GLAZE, Vector3(0.9, 1.2, 0.6), 7, 5)
	var head := b.build()
	b = MB.new()
	from = b.mark()
	b.tube(PackedVector3Array([Vector3(0, 0, 0), Vector3(0, 0.018, -0.028), Vector3(0, 0.05, -0.036), Vector3(0, 0.082, -0.022)]), 0.0105, c, MB.FUR, 6, 0.007)
	b.pattern(from, 4.5)
	var tail := b.build()
	b = MB.new()
	for s: float in [-1.0, 1.0]:
		from = b.mark()
		b.cyl(0.009, 0.0075, 0.05, s * 0.018, -0.05, 0, c, MB.FUR, 6)
		b.pattern(from, 4.5, false, true)
		from = b.mark()
		b.sph(0.0098, s * 0.018, -0.047, 0.003, w, MB.FUR, Vector3(0.95, 0.7, 1.25), 6, 4)
		Coat.lay(b, from, 4.5)
	_mesh[k] = {"body": body, "head": head, "tail": tail, "legs": b.build()}
	return _mesh[k]

static func make(k: int) -> Node3D:
	var m := _parts(k % COATS.size())
	var n := Node3D.new()
	for e: Array in [["body", Vector3(0, 0.072, 0)], ["legs", Vector3(0, 0.052, 0.042)], ["legs", Vector3(0, 0.052, -0.042)], ["head", Vector3(0, 0.112, 0.075)], ["tail", Vector3(0, 0.082, -0.062)]]:
		var i := MeshInstance3D.new()
		i.mesh = m[e[0]]
		i.position = e[1]
		n.add_child(i)
	n.set_meta(&"shade_size", Vector2(0.4, 0.62))
	n.add_to_group(&"afoot")   # (Soles)
	return n

## going = its speed; standing still it sits down, looks about and flicks its tail. rest: 1 curled up asleep, 2 the long
## stretch after a nap (front down, rump up); `at`: whom it looks at while it sits (a turn of the head, radians; 9 = nobody).
static func pose(n: Node3D, going: float, t: float, rest := 0, at := 9.0) -> void:
	var sit: float = move_toward(float(n.get_meta(&"sit", 0.0)), 0.0 if going > 0.0 else 1.0, 0.05)
	n.set_meta(&"sit", sit)
	var w := t * (9.0 + going * 7.0)
	var sw := sin(w) * 0.6 * (1.0 - sit)
	var body := n.get_child(0) as Node3D
	body.rotation.x = -0.75 * sit
	body.position = Vector3(0, 0.072 - 0.006 * sit + absf(sin(w)) * 0.004 * (1.0 - sit), 0.004 * sit)
	(n.get_child(1) as Node3D).rotation.x = sw
	var hind := n.get_child(2) as Node3D
	hind.rotation.x = lerpf(-sw, -1.45, sit)
	hind.position = Vector3(0, lerpf(0.052, 0.016, sit), lerpf(-0.042, -0.02, sit))
	var head := n.get_child(3) as Node3D
	head.position = Vector3(0, lerpf(0.112, 0.142, sit), lerpf(0.075, 0.046, sit))
	head.rotation = Vector3(sin(t * 0.5) * 0.12, sin(t * 0.37 + sin(t * 0.21) * 2.0) * 0.7 * sit, 0)
	var tail := n.get_child(4) as Node3D
	tail.position = Vector3(0, lerpf(0.082, 0.02, sit), lerpf(-0.062, -0.05, sit))
	tail.rotation = Vector3(-1.1 * sit, 0, sin(t * 1.9) * 0.4 + sin(t * 0.7) * 0.3)
	if at < 9.0:
		head.rotation.y = lerp_angle(head.rotation.y, clampf(at, -1.3, 1.3), 0.6 * sit)
	var front := n.get_child(1) as Node3D
	front.position = Vector3(0, 0.052, 0.042)
	body.scale = Vector3.ONE
	var nap: float = move_toward(float(n.get_meta(&"nap", 0.0)), 1.0 if rest == 1 else 0.0, 0.04)
	var long: float = move_toward(float(n.get_meta(&"long", 0.0)), 1.0 if rest == 2 else 0.0, 0.06)
	n.set_meta(&"nap", nap)
	n.set_meta(&"long", long)
	if nap > 0.0:   # curled up on its paws, the tail round it, breathing slowly
		body.rotation.x = lerpf(body.rotation.x, 0.0, nap)
		body.position = body.position.lerp(Vector3(0, 0.038, 0), nap)
		body.scale = Vector3(1.0 + 0.12 * nap, 1.0 + 0.05 * nap * sin(t * 1.7), 1.0 - 0.1 * nap)
		front.rotation.x = lerpf(front.rotation.x, -1.35, nap)
		front.position = front.position.lerp(Vector3(0, 0.014, 0.03), nap)
		head.position = head.position.lerp(Vector3(0.014, 0.05, 0.056), nap)
		head.rotation = head.rotation.lerp(Vector3(0.45, 0.75, 0.2), nap)
		tail.position = tail.position.lerp(Vector3(0.012, 0.016, -0.05), nap)
		tail.rotation = tail.rotation.lerp(Vector3(-1.5, 0, -1.9), nap)
	if long > 0.0:   # front paws far out and the chest down, the rump and the tail up
		body.rotation.x = lerpf(body.rotation.x, 0.42, long)
		body.position = body.position.lerp(Vector3(0, 0.064, 0), long)
		front.rotation.x = lerpf(front.rotation.x, -1.05, long)
		front.position = front.position.lerp(Vector3(0, 0.03, 0.05), long)
		hind.rotation.x = lerpf(hind.rotation.x, 0.0, long)
		hind.position = hind.position.lerp(Vector3(0, 0.052, -0.042), long)
		head.position = head.position.lerp(Vector3(0, 0.07, 0.088), long)
		head.rotation = head.rotation.lerp(Vector3(-0.35, 0, 0), long)
		tail.position = tail.position.lerp(Vector3(0, 0.1, -0.06), long)
		tail.rotation = tail.rotation.lerp(Vector3(0.35, 0, 0), long)
