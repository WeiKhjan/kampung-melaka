class_name HallFlag
extends RefCounted
## The flag of the state at the kampung's own two halls: the Palace at every level, and the Great Hall.
##
## No state had its flag in the fifteenth century (see Negeri); it flies here so that whoever looks at a kampung knows
## which part of the country it belongs to. It stands on a wooden staff of the building's own making: lashed timber
## at the chief's hall, a gilded spire on a lime plinth at the great palace.
##
## The staff and the cloth are NOT part of the building's model (Models keeps one model for every place, for the
## pictures in the menus, the ghost while placing and the challenge runs): Game._make_node hangs them on the building
## that really stands, so they are always those of the place being played, and go with the building's node when it
## is raised, moved, turned or pulled down. A place without a state gets nothing. A work site has no node of this
## kind, so nothing flies there before the building stands.
##
## The cloth is one small mesh with the state's picture (whole, undistorted, the right way round; 2 : 1), drawn once,
## with a canvas heading at the hoist and three cords round the staff; all its movement and its light are in
## shaders/flag_cloth.gdshader: dyed cotton in the village's own sun, shade, mist and night, not a picture stuck on.
## It throws its shadow with the staff (not in the Saver setting, which has no shadows). It always flies the same way
## across the picture (WIND), hoist on the left, whichever way a hall has been turned: `place()` knows a clear spot
## for every turn.

const IDS: PackedStringArray = ["istana", "balai"]
## The way the cloth flies, on the land (x, z): across the picture from left to right, facing the camera.
const WIND := Vector2(0.70710678, -0.70710678)
const COLS := 24           # (Saver: 18 by 5: two folds need their corners)
const ROWS := 8
const BAND := 0.035        # the heading band, of the cloth's width
const AXIS := 0.07         # from the staff's middle to the picture's hoist, of the cloth's width
const LOOP := 0.034        # the cords' loop round the staff
## The dye: the picture's colours as dyed cotton has them (shaders/flag_cloth.gdshader): how much is kept, how far
## black is lifted, how much it is greyed; and the warmth of the thread. No screen white, no pitch black.
const DYE := Vector3(0.72, 0.03, 0.1)
const THREAD := Vector3(1.0, 0.96, 0.88)
const DROP := 0.07         # from the staff's truck down to the cloth's upper edge
const RAISE := 3.5         # seconds a flag takes up the staff after the Palace has been raised

static var _staffs := {}   # "id:lvl" -> the staff
static var _cloths := {}  # Saver or not -> the cloth
static var _mats := {}     # state -> the cloth's material (six at the most: they stay)

## The state whose flag flies in the place being played, "" where there is none.
static func state() -> String:
	return Negeri.of(str(Terrain.site().get("id", "")))

## Where the staff stands at a building turned by `rot`, from the corner of its plan as the model is built:
## at (x, z), `h` high, with a cloth `w` wide (and half as high) flying along `dir` there.
static func place(id: String, lvl: int, rot := 0.0) -> Dictionary:
	var d3 := Basis(Vector3.UP, -rot) * Vector3(WIND.x, 0, WIND.y)
	var dir := Vector2(d3.x, d3.z)
	if id == "istana":   # (the palace is never turned) by the left of its court, clear of banners, gong and trees
		return {"at": Vector2(0.2, 3.25), "h": [2.3, 2.4, 2.6, 2.75, 2.9][clampi(lvl, 1, 5) - 1], "w": 1.38, "dir": dir}
	# the Great Hall: on the rim of its square, where nobody dances or stands, the cloth over its own ground: by the
	# end of the stage while the cloth flies away from it, by the right-hand rim when it flies the other way
	var at := Vector2(0.9, 3.0) if dir.x > 0.0 else Vector2(3.8, 2.6)
	return {"at": at, "h": [2.6, 2.75, 2.9][clampi(lvl, 1, 3) - 1], "w": 1.27, "dir": dir}

## Puts the staff and the flag on a building that stands (Game._make_node). Null for every other building, and in a
## place without a state.
static func hang(b: Game.Bld) -> Node3D:
	if b == null or b.node == null or not IDS.has(b.id):
		return null
	var st := state()
	var tex := Negeri.flag(st)
	if st == "" or tex == null:
		return null
	var p := place(b.id, b.lvl, b.rot)
	var n := Node3D.new()
	n.name = "HallFlag"
	n.position = Vector3(p["at"].x, 0, p["at"].y)
	n.rotation.y = -b.rot   # the staff's own frame lies along the land, so its cloth flies with the wind
	n.set_meta("flag", st)
	var staff := MeshInstance3D.new()
	staff.name = "Staff"
	staff.mesh = _staff(b.id, b.lvl, p["h"])
	n.add_child(staff)
	var cloth := MeshInstance3D.new()
	cloth.name = "Cloth"
	cloth.mesh = _cloth_mesh()
	cloth.material_override = _mat(st, tex)
	# its shadow lies on the ground with the staff's; Saver has no shadows, and need not ask
	cloth.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if Prefs.low else GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	cloth.scale = Vector3.ONE * float(p["w"])
	cloth.rotation.y = atan2(-WIND.y, WIND.x)
	var gap := AXIS * float(p["w"])
	cloth.position = Vector3(WIND.x * gap, float(p["h"]) - DROP, WIND.y * gap)
	n.add_child(cloth)
	b.node.add_child(n)
	return n

## The flag on a building, or null.
static func of(b: Game.Bld) -> Node3D:
	if b == null or b.node == null or not is_instance_valid(b.node):
		return null
	return b.node.get_node_or_null("HallFlag") as Node3D

## The Palace has been raised: its flag goes up the new staff once. Nobody waits for it.
static func hoist(b: Game.Bld) -> void:
	var n := of(b)
	if n == null:
		return
	var cloth := n.get_node("Cloth") as Node3D
	var top := cloth.position.y
	var low := 0.5 + 0.5 * cloth.scale.y
	if top <= low or not n.is_inside_tree():
		return
	cloth.position.y = low
	n.create_tween().tween_property(cloth, "position:y", top, RAISE).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

## A colour of the picture (linear) as the cloth has it, before any light falls on it.
static func dyed(c: Color) -> Color:
	var l := c.r * 0.3 + c.g * 0.59 + c.b * 0.11
	var o := Color(lerpf(c.r, l, DYE.z), lerpf(c.g, l, DYE.z), lerpf(c.b, l, DYE.z))
	return Color((o.r * DYE.x + DYE.y) * THREAD.x, (o.g * DYE.x + DYE.y) * THREAD.y, (o.b * DYE.x + DYE.y) * THREAD.z)

static func _mat(st: String, tex: Texture2D) -> ShaderMaterial:
	if not _mats.has(st):
		var m := ShaderMaterial.new()
		m.shader = load("res://shaders/flag_cloth.gdshader")
		m.set_shader_parameter("flag", tex)
		m.set_shader_parameter("dye", Vector4(DYE.x, DYE.y, DYE.z, 0.0))
		m.set_shader_parameter("thread", THREAD)
		_mats[st] = m
	return _mats[st]

## The cloth at rest: the picture 1 wide and 0.5 high from its upper corner at the hoist, whole on it (UV = the place
## in the picture); left of it the heading band (UV2.x 1) and the three cords looped round the staff (UV2.x 2).
static func _cloth_mesh() -> ArrayMesh:
	var low := Prefs.low
	if _cloths.has(low):
		return _cloths[low]
	var cols := 18 if low else COLS
	var rows := 5 if low else ROWS
	var v := PackedVector3Array()
	var nm := PackedVector3Array()
	var uv := PackedVector2Array()
	var part := PackedVector2Array()
	var ix := PackedInt32Array()
	for j in rows + 1:
		for i in range(-1, cols + 1):
			var q := Vector2(float(i) / cols if i >= 0 else -BAND, float(j) / rows)
			v.append(Vector3(q.x, -0.5 * q.y, 0))
			nm.append(Vector3(0, 0, 1))
			uv.append(q)
			part.append(Vector2(1.0 if i < 0 else 0.0, 0))
	for j in rows:
		for i in cols + 1:
			var a := j * (cols + 2) + i
			ix.append_array([a, a + 1, a + cols + 3, a, a + cols + 3, a + cols + 2])
	for y: float in [-0.035, -0.25, -0.465]:   # a cord: a loop round the staff that ends on the band
		var k0 := v.size()
		for s in 7:
			var ang := TAU * s / 6.0
			var out := Vector3(cos(ang), 0, sin(ang))
			for e: float in [0.013, -0.013]:
				var q3 := Vector3(-AXIS, y + e, 0) + out * LOOP
				v.append(q3)
				nm.append(out)
				uv.append(Vector2(q3.x, -2.0 * q3.y))
				part.append(Vector2(2.0, 0))
		for s in 6:
			var a := k0 + s * 2
			ix.append_array([a, a + 3, a + 2, a, a + 1, a + 3])
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_NORMAL] = nm
	arr[Mesh.ARRAY_TEX_UV] = uv
	arr[Mesh.ARRAY_TEX_UV2] = part
	arr[Mesh.ARRAY_INDEX] = ix
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	m.custom_aabb = AABB(Vector3(-0.12, -1.05, -0.3), Vector3(1.22, 1.2, 0.6))   # with its folds, and hanging in the rain
	_cloths[low] = m
	return m

## The staff of a building at a level: a foot of its own kind, a tapering pole with turned rings, a carved finial.
static func _staff(id: String, lvl: int, h: float) -> ArrayMesh:
	var key := "%s:%d" % [id, lvl]
	if _staffs.has(key):
		return _staffs[key]
	var rich: int = lvl if id == "istana" else [1, 3, 5][clampi(lvl, 1, 3) - 1]   # how splendid: 1 a village's .. 5 a court's
	var b := MB.new()
	var foot := 0.0
	var wood := Models.WD.lightened(0.06) if rich < 3 else Color(0.4, 0.2, 0.13)
	match rich:
		1:   # two crossed sleepers, the pole lashed between pegs
			b.box(0.3, 0.045, 0.07, 0, 0, 0, Models.WD, MB.WOOD)
			b.box(0.07, 0.05, 0.3, 0, 0, 0, Models.WD, MB.WOOD)
			for q: Vector2 in [Vector2(0.05, 0.05), Vector2(-0.05, -0.05)]:
				b.cyl(0.012, 0.016, 0.2, q.x, 0, q.y, Models.WL, MB.WOOD, 4)
			b.cyl(0.036, 0.036, 0.035, 0, 0.13, 0, Models.W_ROPE, MB.WEAVE, 6)
			foot = 0.04
		2:   # a round river stone
			b.cyl(0.085, 0.11, 0.09, 0, 0, 0, Models.STONEC, MB.STONE, 8)
			b.cyl(0.045, 0.05, 0.05, 0, 0.09, 0, Models.WL, MB.WOOD, 6)
			foot = 0.09
		3:   # dressed stone with a timber collar
			b.box(0.2, 0.11, 0.2, 0, 0, 0, Models.STONEC, MB.STONE, Vector3.ZERO, 0.1)
			b.box(0.14, 0.04, 0.14, 0, 0.11, 0, Models.STONEC.darkened(0.08), MB.STONE)
			b.cyl(0.042, 0.05, 0.06, 0, 0.15, 0, Models.ROYAL, MB.GOLD, 6)
			foot = 0.15
		4:   # lime-washed plinth under a tiled coping
			b.box(0.22, 0.15, 0.22, 0, 0, 0, Models.LIME, MB.PLASTER, Vector3.ZERO, 0.1)
			b.box(0.27, 0.035, 0.27, 0, 0.15, 0, Color(0.74, 0.36, 0.24), MB.COL)
			b.cyl(0.044, 0.055, 0.07, 0, 0.185, 0, Models.ROYAL, MB.GOLD, 6)
			foot = 0.185
		_:   # stepped masonry, gilded
			b.box(0.27, 0.1, 0.27, 0, 0, 0, Models.LIME, MB.PLASTER, Vector3.ZERO, 0.1)
			b.box(0.3, 0.03, 0.3, 0, 0.1, 0, Models.ROYAL, MB.GOLD)
			b.box(0.18, 0.1, 0.18, 0, 0.13, 0, Color(0.3, 0.14, 0.1), MB.CARVE)
			b.box(0.21, 0.028, 0.21, 0, 0.23, 0, Models.ROYAL, MB.GOLD)
			b.cyl(0.046, 0.06, 0.08, 0, 0.258, 0, Models.ROYAL, MB.GOLD, 6)
			foot = 0.258
	var r0 := 0.035 if rich < 4 else 0.039   # (a pole that carries a cloth this size, not a wand)
	b.cyl(r0 * 0.66, r0, h - foot, 0, foot, 0, wood, MB.WOOD, 6)
	# turned rings: under the cloth, and where a hand would take the cord
	for y: float in [h - DROP - float(place(id, lvl)["w"]) * 0.5 - 0.06, 0.62]:
		b.cyl(r0 * 0.98, r0 * 0.98, 0.03, 0, y, 0, Models.ROYAL if rich >= 3 else Models.WL, MB.GOLD if rich >= 3 else MB.WOOD, 6)
	b.cyl(0.036, 0.028, 0.022, 0, h - 0.012, 0, Models.ROYAL if rich >= 3 else Models.WL, MB.GOLD if rich >= 3 else MB.WOOD, 6)   # the truck
	if rich <= 2:   # a bud turned from the wood itself
		b.lathe(PackedVector2Array([Vector2(0.024, 0), Vector2(0.034, 0.03), Vector2(0.014, 0.055), Vector2(0.022, 0.08), Vector2(0.003, 0.14)]), 0, h + 0.008, 0, Models.WL, MB.WOOD, 6)
	elif rich == 3:
		Models._w_bud(b, 0, h + 0.008, 0, 1.15)
	else:
		Models._h_spire(b, 0, h + 0.008, 0, 0.62 if rich == 4 else 0.8)
	var m := b.build()
	_staffs[key] = m
	return m
