class_name PotehiDolls
extends RefCounted
## The little actors of the glove-puppet play (PotehiShow) and the booth they play in, built in code. A puppet is one
## mesh on eight bones: robe, head, two sleeves, the hem that swings after it, two boots and what it holds. It stands
## on y = 0 (the seam of its robe) and looks toward +z. Folk of the stage only: a scholar, a lady, a servant, a
## general with pennants on his back and a tiger. No god and no ghost among them.

enum { BODY, HEAD, ARM_L, ARM_R, HEM, FOOT_L, FOOT_R, HELD, BONES }
const CAST := ["scholar", "lady", "servant", "general", "tiger"]

## Where each bone turns, standing at rest.
const AT := [Vector3(0, 0.06, 0), Vector3(0, 0.205, 0.002), Vector3(0.034, 0.186, 0), Vector3(-0.034, 0.186, 0), Vector3(0, 0.125, 0),
	Vector3(0.022, 0.05, 0.02), Vector3(-0.022, 0.05, 0.02), Vector3(-0.05, 0.098, 0.006)]
const ON := [-1, BODY, BODY, BODY, BODY, HEM, HEM, ARM_R]

const EDGE := Basis(Vector3(0, 1, 0), Vector3(0, 0, 1), Vector3(1, 0, 0))   # what is drawn upright in a plane, laid along +z with its edge up
const FACE := Color(0.97, 0.84, 0.71)
const INK := Color(0.1, 0.085, 0.095)
const WHITE := Color(0.96, 0.94, 0.88)
const RED := Color(0.8, 0.12, 0.1)
const GOLD := Color(0.95, 0.75, 0.22)
const LOOK := {
	"scholar": {"robe": Color(0.33, 0.56, 0.84), "trim": Color(0.93, 0.93, 0.9), "belt": Color(0.16, 0.24, 0.5)},
	"lady": {"robe": Color(0.93, 0.42, 0.58), "trim": Color(0.99, 0.86, 0.5), "belt": Color(0.36, 0.68, 0.6)},
	"servant": {"robe": Color(0.43, 0.62, 0.33), "trim": Color(0.86, 0.76, 0.52), "belt": Color(0.5, 0.3, 0.16)},
	"general": {"robe": Color(0.93, 0.6, 0.14), "trim": Color(0.75, 0.13, 0.1), "belt": Color(0.75, 0.13, 0.1)},
	"tiger": {"robe": Color(0.95, 0.58, 0.16), "trim": Color(0.98, 0.93, 0.82), "belt": Color(0.12, 0.09, 0.08)},
}

static var _mesh := {}
static var _skin: Skin

static func rest(k: int) -> Transform3D:
	return Transform3D(Basis.IDENTITY, AT[k] - (AT[ON[k]] if ON[k] >= 0 else Vector3.ZERO))

## A puppet on its bones, ready to be moved.
static func make(id: String) -> Skeleton3D:
	var s := Skeleton3D.new()
	for k in BONES:
		s.add_bone("p%d" % k)
		s.set_bone_parent(k, ON[k])
		s.set_bone_rest(k, rest(k))
		s.set_bone_pose_position(k, rest(k).origin)
	if _skin == null:
		_skin = s.create_skin_from_rest_transforms()
	var mi := MeshInstance3D.new()
	mi.mesh = mesh(id)
	mi.skin = _skin
	mi.custom_aabb = AABB(Vector3(-0.4, -0.4, -0.4), Vector3(0.8, 1.0, 0.8))
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	s.add_child(mi)
	mi.skeleton = NodePath("..")
	return s

static func mesh(id: String) -> ArrayMesh:
	if not _mesh.has(id):
		var w := Elephant.Weave.new()
		for k in BONES:
			var b := MB.new()
			_part(b, id, k)
			if b.solid.v.is_empty():
				continue
			b.pattern(0, 2.6)   # (a hand's length high: the weave is as fine)
			w.add(b, func(p: Vector3, _i: int) -> Array:
				if k != BODY:
					return [k, 1.0, k, 0.0]
				var h := 1.0 - smoothstep(0.015, 0.125, p.y)
				return [BODY, 1.0 - h, HEM, h])
		_mesh[id] = w.build()
	return _mesh[id]

static func _v(a: Array) -> PackedVector2Array:
	return PackedVector2Array(a)

static func _p(a: Array) -> PackedVector3Array:
	return PackedVector3Array(a)

static func _part(b: MB, id: String, k: int) -> void:
	var l: Dictionary = LOOK[id]
	var robe: Color = l["robe"]
	var trim: Color = l["trim"]
	var belt: Color = l["belt"]
	var beast := id == "tiger"
	match k:
		BODY:
			b.base = Transform3D(Basis.IDENTITY.scaled(Vector3(1, 1, 0.8)), Vector3.ZERO)
			var kind := MB.FUR if beast else MB.SILK
			b.lathe(_v([Vector2(0.066, 0.0), Vector2(0.064, 0.012), Vector2(0.055, 0.05), Vector2(0.044, 0.09), Vector2(0.037, 0.122), Vector2(0.04, 0.155), Vector2(0.038, 0.182), Vector2(0.022, 0.198), Vector2(0.012, 0.206)]), 0, 0, 0, robe, kind, 14)
			b.lathe(_v([Vector2(0.0675, -0.001), Vector2(0.066, 0.016)]), 0, 0, 0, trim, MB.SONGKET if not beast else MB.FUR, 14)
			b.torus(0.0385, 0.006, 0, 0.122, 0, belt, MB.SILK, 14, 5)
			b.base = Transform3D.IDENTITY
			if beast:
				for q in 4:   # stripes round the flanks
					for s: float in [-1.0, 1.0]:
						var y := 0.03 + q * 0.04
						var r := lerpf(0.062, 0.041, q / 3.0)
						b.tube(_p([Vector3(s * r * 0.75, y + 0.008, r * 0.56), Vector3(s * r * 1.02, y, 0), Vector3(s * r * 0.7, y + 0.01, -r * 0.6)]), 0.0042, INK, MB.FUR, 4, 0.0015)
				b.sph(0.03, 0, 0.15, 0.018, trim, MB.FUR, Vector3(0.9, 1.3, 0.7), 8, 5)
				b.tube(_p([Vector3(0, 0.05, -0.045), Vector3(0.012, 0.045, -0.085), Vector3(0.03, 0.09, -0.105), Vector3(0.024, 0.14, -0.1)]), 0.009, robe, MB.FUR, 6, 0.007)
				b.sph(0.0105, 0.024, 0.144, -0.1, INK, MB.FUR, Vector3.ONE, 6, 4)
				return
			for s: float in [-1.0, 1.0]:   # the collar crossed over the breast, the belt's ends
				b.tube(_p([Vector3(s * 0.017, 0.201, 0.004), Vector3(s * 0.012, 0.178, 0.0335), Vector3(-s * 0.012, 0.142, 0.036)]), 0.0048, trim, MB.SILK, 4)
				b.box(0.008, 0.052, 0.003, s * 0.006, 0.068, 0.047, belt, MB.SILK, Vector3(-0.2, 0, s * 0.08))
			b.box(0.034, 0.078, 0.004, 0, 0.016, 0.0545, trim if id != "general" else RED, MB.SONGKET, Vector3(-0.19, 0, 0))   # the worked panel down the front
			match id:
				"general":   # plates, a lion's knob for a buckle, four pennants
					b.sph(0.009, 0, 0.122, 0.036, GOLD, MB.GOLD, Vector3(1.2, 1, 0.7), 8, 5)
					for s: float in [-1.0, 1.0]:
						b.sph(0.02, s * 0.037, 0.19, 0, GOLD, MB.GOLD, Vector3(1.1, 0.6, 1.1), 8, 5)
						for q in 2:
							var foot := Vector3(s * 0.012, 0.15, -0.03)
							var top := Vector3(s * (0.04 + q * 0.042), 0.33 - q * 0.032, -0.052)
							b.tube(_p([foot, top]), 0.0021, WHITE, MB.BAMBOO, 4)
							var c: Color = [RED, Color(0.2, 0.55, 0.42)][q]
							var out := Vector3(s * 0.052, -0.012, -0.012)
							var tri := _p([top, top + out, top.lerp(foot, 0.36)])
							Models._w_poly(b, tri, c, MB.SILK, Vector3(0, 0, 1))
							Models._w_poly(b, _p([tri[2], tri[1], tri[0]]), c, MB.SILK, Vector3(0, 0, -1))
				"lady":
					b.tube(_p([Vector3(-0.034, 0.192, -0.018), Vector3(-0.045, 0.16, 0.02), Vector3(-0.04, 0.1, 0.045)]), 0.0055, belt, MB.SILK, 5, 0.004)   # a scarf
					b.tube(_p([Vector3(0.034, 0.192, -0.018), Vector3(0.045, 0.16, 0.02), Vector3(0.04, 0.09, 0.047)]), 0.0055, belt, MB.SILK, 5, 0.004)
				"servant":   # an open jerkin
					for s: float in [-1.0, 1.0]:
						b.tube(_p([Vector3(s * 0.03, 0.193, 0.006), Vector3(s * 0.031, 0.16, 0.024), Vector3(s * 0.033, 0.126, 0.026)]), 0.0085, Color(0.45, 0.3, 0.18), MB.COTTON, 5)
		HEAD:
			_head(b, id)
		ARM_L, ARM_R:
			var s := 1.0 if k == ARM_L else -1.0
			var a := Vector3(s * 0.032, 0.188, 0)
			var wide := {"scholar": 0.022, "lady": 0.023, "servant": 0.0155, "general": 0.0165, "tiger": 0.015}[id] as float
			var c1 := Vector3(s * 0.046, 0.138, 0.002)
			var c2 := Vector3(s * 0.051, 0.106, 0.005)
			var cl := MB.FUR if beast else MB.SILK
			b.tube(_p([a, c1]), 0.0135, robe, cl, 8, lerpf(0.0135, wide, 0.55))
			b.tube(_p([c1, c2]), lerpf(0.0135, wide, 0.55), robe, cl, 8, wide)
			if beast:
				b.sph(0.0185, s * 0.052, 0.098, 0.008, trim, MB.FUR, Vector3(1, 0.85, 1.15), 8, 5)
				for q in 3:
					b.sph(0.0035, s * 0.052 + (q - 1) * 0.009, 0.089, 0.026, INK, MB.LEATHER, Vector3(0.7, 0.7, 1.5), 4, 3)
				b.torus(0.0145, 0.003, s * 0.043, 0.15, 0.002, INK, MB.FUR, 8, 3)
				return
			b.torus(wide * 0.95, 0.0034, c2.x, c2.y, c2.z, trim, MB.SILK, 10, 4)
			b.sph(0.0115, s * 0.0515, 0.095, 0.007, FACE, MB.SKIN, Vector3(0.85, 1.15, 0.95), 8, 5)
			if id == "lady":   # a white sleeve hangs from the cuff
				b.tube(_p([Vector3(s * 0.054, 0.104, -0.004), Vector3(s * 0.058, 0.074, -0.012), Vector3(s * 0.056, 0.05, -0.008)]), 0.0095, WHITE, MB.SILK, 6, 0.013)
		FOOT_L, FOOT_R:
			var s := 1.0 if k == FOOT_L else -1.0
			var boot := robe if beast else ([INK, INK, INK, INK, INK][0] as Color)
			b.tube(_p([Vector3(s * 0.022, 0.045, 0.012), Vector3(s * 0.022, -0.008, 0.024)]), 0.0095, boot if beast or id != "lady" else trim, MB.FUR if beast else MB.COTTON, 6)
			b.sph(0.0125, s * 0.022, -0.01, 0.036, boot if id != "lady" else belt, MB.FUR if beast else MB.SILK, Vector3(0.9, 0.7, 1.65), 8, 5)
			if not beast:
				b.box(0.02, 0.005, 0.04, s * 0.022, -0.0215, 0.036, WHITE, MB.COTTON)
		HELD:
			var h := AT[HELD] as Vector3
			match id:
				"scholar":   # a straight sword
					b.box(0.0085, 0.0035, 0.125, h.x, h.y - 0.002, h.z + 0.082, Color(0.86, 0.88, 0.9), MB.GOLD)
					b.box(0.024, 0.006, 0.007, h.x, h.y - 0.003, h.z + 0.017, GOLD, MB.GOLD)
					b.tube(_p([h + Vector3(0, 0, -0.018), h + Vector3(0, 0, 0.016)]), 0.0044, RED, MB.ROPE, 6)
					b.tube(_p([h + Vector3(0, 0, -0.018), h + Vector3(0, -0.03, -0.024)]), 0.003, RED, MB.ROPE, 4)
				"general":   # a halberd with a broad blade
					b.tube(_p([h + Vector3(0, 0, -0.085), h + Vector3(0, 0, 0.115)]), 0.0038, Color(0.42, 0.24, 0.14), MB.WOOD, 6)
					b.base = Transform3D(EDGE, h + Vector3(0, 0, 0.106))
					b.extrude(_v([Vector2(-0.006, 0.0), Vector2(0.01, 0.0), Vector2(0.022, 0.03), Vector2(0.016, 0.062), Vector2(-0.004, 0.078), Vector2(0.002, 0.04), Vector2(-0.008, 0.02)]), 0.0032, 0, 0, 0, Color(0.86, 0.88, 0.9), MB.GOLD)
					b.base = Transform3D.IDENTITY
					b.sph(0.0095, h.x, h.y, h.z + 0.104, RED, MB.HAIR, Vector3(1, 1, 1.3), 7, 4)
				"servant":   # the broom he defends the house with
					b.tube(_p([h + Vector3(0, 0, -0.05), h + Vector3(0, 0, 0.09)]), 0.0038, Color(0.72, 0.56, 0.3), MB.BAMBOO, 6)
					b.tube(_p([h + Vector3(0, 0, 0.085), h + Vector3(0, -0.004, 0.142)]), 0.0075, Color(0.8, 0.64, 0.34), MB.THATCH, 7, 0.021)
					b.torus(0.0095, 0.0025, h.x, h.y, h.z + 0.094, RED, MB.ROPE, 8, 3, Vector3(PI * 0.5, 0, 0))
				"lady":   # a folding fan, open
					var f := _v([Vector2(0, 0)])
					for q in 9:
						var a := lerpf(-0.95, 0.95, q / 8.0)
						f.append(Vector2(sin(a), cos(a)) * 0.062)
					b.base = Transform3D(Basis(Vector3(0.8, 0.6, 0), Vector3(0, 0, 1), Vector3(0.6, -0.8, 0)), h + Vector3(0, 0, 0.008))   # (its broad side to the people)
					b.extrude(f, 0.003, 0, 0, 0, Color(0.99, 0.95, 0.84), MB.SILK)
					for q in 5:
						var a := lerpf(-0.9, 0.9, q / 4.0)
						b.tube(_p([Vector3.ZERO, Vector3(sin(a) * 0.064, cos(a) * 0.064, 0)]), 0.0024, RED, MB.BAMBOO, 4)
					b.base = Transform3D.IDENTITY

static func _head(b: MB, id: String) -> void:
	var y := 0.247
	if id == "tiger":
		var fur: Color = LOOK[id]["robe"]
		b.sph(0.049, 0, y, 0.002, fur, MB.FUR, Vector3(1.12, 0.95, 0.98), 14, 9)
		b.sph(0.023, 0, y - 0.014, 0.042, WHITE, MB.FUR, Vector3(1.35, 0.85, 0.8), 10, 6)
		b.sph(0.0085, 0, y - 0.002, 0.06, Color(0.75, 0.3, 0.3), MB.LEATHER, Vector3(1.3, 0.8, 0.7), 7, 4)
		b.box(0.024, 0.007, 0.004, 0, y - 0.03, 0.053, Color(0.6, 0.08, 0.08), MB.LEATHER)
		for s: float in [-1.0, 1.0]:
			b.sph(0.017, s * 0.041, y + 0.041, -0.004, fur, MB.FUR, Vector3(1, 1, 0.55), 8, 5)
			b.sph(0.0105, s * 0.041, y + 0.041, 0.004, WHITE, MB.FUR, Vector3(1, 1, 0.5), 6, 4)
			b.sph(0.0115, s * 0.022, y + 0.013, 0.0405, WHITE, MB.GLAZE, Vector3(1, 1.1, 0.6), 8, 5)
			b.sph(0.0066, s * 0.0215, y + 0.0125, 0.0465, INK, MB.GLAZE, Vector3(1, 1.2, 0.5), 7, 4)
			b.tube(_p([Vector3(s * 0.05, y + 0.012, 0.014), Vector3(s * 0.036, y + 0.004, 0.037)]), 0.0036, INK, MB.FUR, 4, 0.0012)
			b.tube(_p([Vector3(s * 0.05, y - 0.012, 0.012), Vector3(s * 0.038, y - 0.013, 0.034)]), 0.0036, INK, MB.FUR, 4, 0.0012)
			for q in 2:   # whiskers
				b.tube(_p([Vector3(s * 0.024, y - 0.012 - q * 0.007, 0.054), Vector3(s * 0.062, y - 0.006 - q * 0.014, 0.05)]), 0.0011, WHITE, MB.HAIR, 3)
		for q in 3:
			b.tube(_p([Vector3(-0.012 + 0.004 * q, y + 0.034 - q * 0.007, 0.036 + q * 0.004), Vector3(0.012 - 0.004 * q, y + 0.034 - q * 0.007, 0.036 + q * 0.004)]), 0.0028, INK, MB.FUR, 4)
		return
	var skin := FACE if id != "general" else Color(0.93, 0.7, 0.52)
	b.lathe(_v([Vector2(0.012, 0.2), Vector2(0.013, 0.212)]), 0, 0, 0, skin, MB.SKIN, 8)
	b.sph(0.044, 0, y, 0, skin, MB.SKIN, Vector3(0.97, 1.05, 0.96), 16, 11, 0.0, 0, 0.12)
	b.sph(0.0062, 0, y - 0.004, 0.0425, skin.darkened(0.05), MB.SKIN, Vector3(0.9, 1.1, 0.9), 7, 5)
	for s: float in [-1.0, 1.0]:
		b.sph(0.0068, s * 0.0165, y + 0.0035, 0.0385, INK, MB.GLAZE, Vector3(0.95, 1.35, 0.5), 8, 5)
		b.sph(0.0021, s * 0.0165 + 0.002, y + 0.0075, 0.0418, WHITE, MB.GLAZE, Vector3.ONE, 5, 3)
		b.sph(0.0085, s * 0.026, y - 0.0125, 0.0325, Color(0.96, 0.52, 0.5) if id != "general" else Color(0.86, 0.38, 0.26), MB.SKIN, Vector3(1.1, 0.8, 0.45), 7, 4)
		var up := {"general": 0.007, "servant": -0.004}.get(id, 0.002) as float
		b.tube(_p([Vector3(s * 0.0085, y + 0.0165 - up * 0.4, 0.0415), Vector3(s * 0.025, y + 0.0165 + up, 0.0365)]), 0.0026 if id == "general" else 0.0017, INK, MB.COL, 4, 0.001)
		b.sph(0.0085, s * 0.0425, y - 0.001, -0.002, skin, MB.SKIN, Vector3(0.6, 1.1, 0.9), 6, 4)
	b.sph(0.0052, 0, y - 0.0195, 0.0385, Color(0.75, 0.14, 0.13), MB.SKIN, Vector3(1.5 if id != "servant" else 2.4, 0.6, 0.5), 7, 4)
	match id:
		"scholar":   # a black gauze cap with two ribbons behind
			b.sph(0.047, 0, y + 0.006, -0.0055, INK, MB.HAIR, Vector3(1.0, 1.02, 0.98), 14, 7)
			b.lathe(_v([Vector2(0.044, 0), Vector2(0.0455, 0.016), Vector2(0.04, 0.03), Vector2(0.03, 0.036), Vector2(0.001, 0.037)]), 0, y + 0.018, -0.005, Color(0.13, 0.15, 0.24), MB.SILK, 14)
			b.lathe(_v([Vector2(0.03, 0), Vector2(0.031, 0.02), Vector2(0.02, 0.028), Vector2(0.001, 0.029)]), 0, y + 0.047, -0.014, Color(0.13, 0.15, 0.24), MB.SILK, 12)
			b.box(0.011, 0.013, 0.004, 0, y + 0.024, 0.0405, Color(0.6, 0.88, 0.76), MB.GLAZE)
			for s: float in [-1.0, 1.0]:
				b.box(0.013, 0.085, 0.003, s * 0.014, y - 0.055, -0.052, Color(0.2, 0.24, 0.42), MB.SILK, Vector3(0.12, 0, s * 0.1))
		"lady":   # hair dressed high, flowers and pins
			b.sph(0.0475, 0, y + 0.006, -0.0075, INK, MB.HAIR, Vector3(1.03, 1.03, 0.98), 14, 8)
			b.sph(0.021, 0, y + 0.057, -0.012, INK, MB.HAIR, Vector3(1.25, 0.95, 1), 10, 6)
			for s: float in [-1.0, 1.0]:
				b.torus(0.0135, 0.0065, s * 0.031, y + 0.043, -0.012, INK, MB.HAIR, 10, 5, Vector3(PI * 0.5, 0, 0))
				b.sph(0.0135, s * 0.043, y - 0.02, -0.004, INK, MB.HAIR, Vector3(0.65, 1.9, 0.8), 7, 5)
				b.tube(_p([Vector3(s * 0.034, y + 0.03, 0.022), Vector3(s * 0.054, y + 0.028, 0.02)]), 0.002, GOLD, MB.GOLD, 4)
				b.tube(_p([Vector3(s * 0.054, y + 0.028, 0.02), Vector3(s * 0.055, y - 0.006, 0.022)]), 0.0022, RED, MB.ROPE, 4)
			for q in 5:
				var a := (q - 2) * 0.42
				b.sph(0.0085, sin(a) * 0.043, y + 0.031 + cos(a) * 0.006, 0.026 - absf(a) * 0.012, [Color(1, 0.96, 0.9), Color(0.98, 0.5, 0.6)][q % 2], MB.PEEL, Vector3(1, 1, 0.7), 7, 4)
		"servant":   # a pointed felt cap, whiskers like a paintbrush, a red nose
			b.sph(0.046, 0, y + 0.004, -0.006, INK, MB.HAIR, Vector3(1.0, 1.0, 0.98), 12, 7)
			b.lathe(_v([Vector2(0.0475, 0), Vector2(0.046, 0.01), Vector2(0.036, 0.034), Vector2(0.016, 0.062), Vector2(0.001, 0.07)]), 0, y + 0.02, -0.004, Color(0.6, 0.42, 0.26), MB.COTTON, 12, Vector3(-0.14, 0, 0.1))
			b.torus(0.047, 0.0055, 0, y + 0.021, -0.004, Color(0.44, 0.29, 0.18), MB.COTTON, 14, 5)
			b.sph(0.0092, 0, y - 0.004, 0.0455, Color(0.95, 0.42, 0.34), MB.SKIN, Vector3.ONE, 8, 5)
			for s: float in [-1.0, 1.0]:
				b.tube(_p([Vector3(s * 0.006, y - 0.013, 0.043), Vector3(s * 0.024, y - 0.02, 0.044)]), 0.0023, INK, MB.HAIR, 4, 0.0008)
			b.tube(_p([Vector3(0, y - 0.034, 0.035), Vector3(0, y - 0.062, 0.043)]), 0.005, INK, MB.HAIR, 6, 0.0015)
		"general":   # a gilt helmet with a red tuft and two long plumes, a full black beard
			b.sph(0.0465, 0, y + 0.004, -0.006, INK, MB.HAIR, Vector3(1.0, 1.0, 0.97), 12, 7)
			b.lathe(_v([Vector2(0.0495, 0), Vector2(0.049, 0.012), Vector2(0.038, 0.034), Vector2(0.012, 0.047), Vector2(0.004, 0.062), Vector2(0.001, 0.066)]), 0, y + 0.017, -0.003, GOLD, MB.GOLD, 14)
			b.sph(0.0115, 0, y + 0.084, -0.003, RED, MB.HAIR, Vector3(1, 1.15, 1), 8, 5)
			b.extrude(_v([Vector2(-0.018, 0), Vector2(0.018, 0), Vector2(0.024, 0.016), Vector2(0, 0.034), Vector2(-0.024, 0.016)]), 0.004, 0, y + 0.018, 0.044, RED, MB.GOLD, Vector3(-0.2, 0, 0))
			for s: float in [-1.0, 1.0]:
				b.tube(_p([Vector3(s * 0.02, y + 0.05, -0.01), Vector3(s * 0.05, y + 0.12, -0.03), Vector3(s * 0.088, y + 0.135, -0.07), Vector3(s * 0.112, y + 0.105, -0.105)]), 0.0042, Color(0.66, 0.4, 0.2), MB.FEATHER, 5, 0.0018)
				b.sph(0.013, s * 0.046, y + 0.002, 0.0, GOLD, MB.GOLD, Vector3(0.4, 1.3, 1), 8, 5)
			b.sph(0.027, 0, y - 0.036, 0.0265, INK, MB.HAIR, Vector3(1.05, 1.35, 0.55), 10, 6)

## A puppet laid by: hung up by its seam, head down, on the rail behind the stage.
static func _hung(b: MB, id: String, at: Vector3, turn: float) -> void:
	for k in HELD:
		b.base = Transform3D(Basis(Vector3.UP, turn) * Basis(Vector3.RIGHT, PI), at)
		if k == BODY:
			_part_at(b, id, k, b.base)
		else:
			_part(b, id, k)
	b.base = Transform3D.IDENTITY

static func _part_at(b: MB, id: String, k: int, at: Transform3D) -> void:   # (the robe sets a base of its own)
	var from := b.solid.v.size()
	_part(b, id, k)
	for i in range(from, b.solid.v.size()):
		b.solid.v[i] = at * b.solid.v[i]
		b.solid.n[i] = at.basis * b.solid.n[i]

# ---------- the booth ----------

const FLOOR := 0.5          # height of the stage: the seam of a puppet's robe
const PLAY_Z := 0.19        # the line along which they play
const BIG := 1.32           # they are made life-size and shown a third larger, for the back rows
const PLANK := 0.19        # what the puppeteers stand on, so that their hands come up behind the ledge
const PIT_Z := -0.13

## The booth of the glove-puppet play (po te hi): a gilt front, a cloth behind the actors, and the puppeteers' place
## behind that, open at the sides and the back. 1.5 x 0.95, front +z.
static func booth(b: MB) -> void:
	var red := Color(0.5, 0.12, 0.08)
	for x: float in [-0.68, 0.68]:
		for z: float in [-0.5, 0.36]:
			b.box(0.045, 1.5, 0.045, x, 0, z, red, MB.WOOD)
		b.box(0.03, 0.03, 0.86, x, 1.43, -0.07, red, MB.WOOD)
		b.box(0.03, 0.03, 0.86, x, 0.46, -0.07, red, MB.WOOD)
	# the ledge, the floor under the actors (in shade), the apron
	b.box(1.4, 0.035, 0.07, 0, 0.465, 0.335, Color(0.55, 0.36, 0.2), MB.WOOD)
	b.box(1.32, 0.02, 0.25, 0, 0.43, 0.18, Color(0.16, 0.08, 0.07), MB.WOOD)
	b.box(1.36, 0.44, 0.02, 0, 0.025, 0.372, RED, MB.SONGKET)
	for k in 7:
		Models._w_poly(b, _p([Vector3(-0.6 + k * 0.2 - 0.1, 0.468, 0.387), Vector3(-0.6 + k * 0.2 + 0.1, 0.468, 0.387), Vector3(-0.6 + k * 0.2, 0.35, 0.387)]), [GOLD, Color(0.16, 0.5, 0.4)][k % 2], MB.CLOTH, Vector3(0, 0, 1))
	# a low carved rail along the ledge
	for k in 22:
		b.cyl(0.006, 0.008, 0.026, -0.525 + k * 0.05, 0.5, 0.345, GOLD, MB.GOLD, 6)
	b.box(1.1, 0.011, 0.016, 0, 0.525, 0.345, GOLD, MB.CARVE)
	# the cloth behind them hangs from a cord, with a way in and out at each end
	b.tube(_p([Vector3(-0.66, 0.82, 0.06), Vector3(0, 0.808, 0.06), Vector3(0.66, 0.82, 0.06)]), 0.006, GOLD, MB.ROPE, 5)
	b.box(0.84, 0.31, 0.012, 0, 0.49, 0.06, Color(0.17, 0.27, 0.5), MB.SONGKET)
	b.box(0.84, 0.045, 0.016, 0, 0.763, 0.062, GOLD, MB.SONGKET)
	for s: float in [-1.0, 1.0]:
		for q in 2:   # the two door cloths, in folds
			b.cyl(0.024, 0.03, 0.31, s * (0.46 + q * 0.045), 0.5, 0.06, Color(0.72, 0.1, 0.16), MB.SILK, 8)
		b.box(0.1, 0.68, 0.035, s * 0.61, 0.5, 0.345, GOLD, MB.CARVE)   # carved wings
		for q in 1:   # the curtain drawn aside
			b.cyl(0.02, 0.028, 0.6, s * (0.545 - q * 0.035), 0.57, 0.32, Color(0.72, 0.1, 0.16), MB.SILK, 8)
		ModelsFest._lantern(b, s * 0.82, 1.4, 0.4, 0.95, Color(0.66, 0.07, 0.03), 7)
		# an oil lamp at either side, before the actors
		b.tube(_p([Vector3(s * 0.42, 1.2, 0.32), Vector3(s * 0.42, 1.12, 0.32)]), 0.004, GOLD, MB.GOLD, 4)
		b.lathe(_v([Vector2(0.008, 0), Vector2(0.034, 0.014), Vector2(0.036, 0.026), Vector2(0.02, 0.03)]), s * 0.42, 1.09, 0.32, GOLD, MB.GOLD, 10)
		b.sph(0.013, s * 0.42, 1.14, 0.32, Color(1.0, 0.78, 0.36), MB.GLOW, Vector3(0.8, 1.7, 0.8), 7, 5)
	b.box(1.36, 0.15, 0.04, 0, 1.2, 0.34, GOLD, MB.CARVE)
	b.box(1.36, 0.02, 0.05, 0, 1.19, 0.345, RED, MB.WOOD)
	# the puppeteers' plank, and behind them the rail where the others wait their turn, head down
	b.box(1.24, 0.03, 0.4, 0, PLANK - 0.03, PIT_Z - 0.06, Color(0.5, 0.34, 0.2), MB.WOOD)
	for x: float in [-0.5, 0.0, 0.5]:
		b.box(0.06, PLANK - 0.03, 0.34, x, 0, PIT_Z - 0.06, Color(0.4, 0.26, 0.16), MB.WOOD)
	b.tube(_p([Vector3(0.69, 1.02, -0.47), Vector3(0.69, 1.02, 0.3)]), 0.009, Color(0.72, 0.56, 0.3), MB.BAMBOO, 6)
	_hung(b, "lady", Vector3(0.7, 1.0, -0.34), PI * 0.5)
	_hung(b, "servant", Vector3(0.7, 1.0, -0.16), PI * 0.5)
	b.roof(1.68, 0.3, 1.16, 0, 1.48, -0.07, Color(0.24, 0.48, 0.38), false, 0.35, 0.1, 0.05, 0.04, MB.TILE)

## The small drum on its stand, for the one who beats time. Its skin at y = 0.235.
static func drum(b: MB) -> void:
	for k in 4:
		var a := TAU * (k + 0.5) / 4.0
		b.tube(_p([Vector3(cos(a) * 0.085, 0, sin(a) * 0.085), Vector3(cos(a) * 0.058, 0.17, sin(a) * 0.058)]), 0.008, Color(0.42, 0.24, 0.14), MB.WOOD, 5)
	b.lathe(_v([Vector2(0.062, 0.12), Vector2(0.082, 0.15), Vector2(0.086, 0.18), Vector2(0.08, 0.215), Vector2(0.07, 0.232)]), 0, 0, 0, Color(0.72, 0.14, 0.1), MB.WOOD, 16)
	b.lathe(_v([Vector2(0.071, 0.231), Vector2(0.068, 0.235), Vector2(0.001, 0.236)]), 0, 0, 0, Color(0.94, 0.86, 0.68), MB.LEATHER, 16)
	for k in 12:
		var a := TAU * k / 12.0
		b.sph(0.0045, cos(a) * 0.0745, 0.222, sin(a) * 0.0745, GOLD, MB.GOLD, Vector3.ONE, 5, 3)
