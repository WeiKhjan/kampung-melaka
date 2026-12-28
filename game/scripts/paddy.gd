class_name Paddy
extends RefCounted
## The wet-rice field as it is seen: where its bunds, plots and clumps lie, and how each clump looks at every point of
## a batch (Game.Bld.prog). The earth and the water are in the model (Models._sawah); the rice is one MultiMesh
## (Game.Bld.rice), so a field is drawn in as many calls as before.
##
## Four small plots between raised bunds, in the building's own frame (z toward the front):
##   0 back left   the nursery bed, and the buffalo's wallow in its front corner
##   1 back right  ploughed by the buffalo: cut first, planted last
##   2 front left  the large plot, planted first
##   3 front right the small plot
## A grass path (the lane) runs between the back and the front plots; the buffalo walks on it (Kerbau).
## The farmers' places (Life.WORK, LifeSpots) all lie in the two front plots: no clump is set where one stands.

const IN := 0.21                 # inner foot of the bund round the field
const LANE_Z := 1.47             # middle of the path between back and front
const LANE_W := 0.3
const BACK_X := 1.0              # middle of the bund between plots 0 and 1
const FRONT_X := 2.1             # ... and between plots 2 and 3
const BUND_W := 0.16
const WATER_Y := 0.035
const PLOTS: Array[Rect2] = [Rect2(0.21, 0.21, 0.71, 1.11), Rect2(1.08, 0.21, 1.71, 1.11), Rect2(0.21, 1.62, 1.81, 1.17), Rect2(2.18, 1.62, 0.61, 1.17)]
const SOW := [Vector2(0.8, 1.0), Vector2(0.55, 0.85), Vector2(0.0, 0.5), Vector2(0.35, 0.6)]   # each plot's share of the planting days
const CUT := [Vector2(0.3, 0.4), Vector2(0.0, 0.3), Vector2(0.5, 1.0), Vector2(0.4, 0.5)]          # ... and of the cutting
const WALLOW := Vector2(0.56, 1.08)      # where the buffalo lies in the mud
const WALLOW_AT := Rect2(0.22, 0.8, 0.7, 0.52)
const HUT := Rect2(2.22, 0.12, 0.62, 0.86)   # the field hut and its ladder
const NURSERY := 16              # seedlings in the nursery bed
const SHEAVES: Array[Vector2] = [Vector2(0.42, 2.57), Vector2(0.98, 2.6), Vector2(1.0, 1.82), Vector2(1.95, 2.1), Vector2(2.34, 1.8), Vector2(0.5, 0.45), Vector2(1.7, 0.6)]
const SEEDLING := Color(0.6, 0.86, 0.16)
const YOUNG := Color(0.52, 0.82, 0.14)
const GREEN := Color(0.5, 0.8, 0.14)
const GOLD := Color(0.98, 0.78, 0.22)
const STRAW := Color(0.84, 0.72, 0.42)

## The clumps of one level's field: where each stands and when its turn comes.
class Lay:
	var at := PackedVector2Array()
	var sow := PackedFloat32Array()     # 0..1 through the planting
	var cut := PackedFloat32Array()     # 0..1 through the cutting
	var plot := PackedInt32Array()
	var bed := PackedVector2Array()     # the nursery's seedlings
	func count() -> int:
		return at.size() + bed.size() + Paddy.SHEAVES.size()

static var _lay := {}
static var _spots := PackedVector2Array()

## Where the farmers stand to work, at any level (the field's own frame).
static func spots() -> PackedVector2Array:
	if _spots.is_empty():
		for key: String in LifeSpots.AT:
			if key.begins_with("sawah@"):
				var p: Vector3 = LifeSpots.AT[key]
				_spots.append(Vector2(p.x, p.z))
		for row: Array in Life.WORK["sawah"]:
			for line: String in row:
				for w: String in line.split(" ", false):
					if w.contains(",") and not w.contains("="):
						_spots.append(Vector2(float(w.get_slice(",", 0)), float(w.get_slice(",", 1))))
	return _spots

static func _h(k: int, s: int) -> float:
	var v := sin(float(k) * 12.9898 + float(s) * 78.233 + 1.7) * 43758.5453
	return v - floorf(v)

static func lay(lvl: int) -> Lay:
	if _lay.has(lvl):
		return _lay[lvl]
	var l := Lay.new()
	var keep := spots()
	for p in PLOTS.size():
		var r := PLOTS[p]
		# (the rows nearest the path stand back from it: the buffalo turns round there)
		var z0 := r.position.y + (0.11 if p < 2 else 0.18)
		var z1 := r.end.y - (0.18 if p < 2 else 0.11)
		var rows := int((z1 - z0) / 0.2) + 1
		var cols := int((r.size.x - 0.16) / 0.078) + 1
		for j in rows:
			var z := z0 + (z1 - z0) * j / maxf(1.0, rows - 1.0)
			for i in cols:
				var k := l.at.size()
				var x := r.position.x + 0.08 + (r.size.x - 0.16) * i / maxf(1.0, cols - 1.0)
				var q := Vector2(x + 0.02 * (_h(k, 1) - 0.5), z + 0.012 * (_h(k, 2) - 0.5))   # straight rows: set along a string
				if HUT.has_point(q) or WALLOW_AT.has_point(q) or q.distance_to(Vector2(0.62, 2.32)) < 0.1:   # (the scarecrow's pole)
					continue
				if lvl == 1 and q.distance_to(Vector2(0.4, 0.75)) < 0.1:   # under the spout
					continue
				if lvl >= 2 and (q.distance_to(Vector2(1.75, 0.32)) < 0.12 or q.distance_to(Vector2(1.98, 0.4)) < 0.12):   # the ducks
					continue
				var taken := false
				for s in keep:
					taken = taken or s.distance_to(q) < 0.1
				if taken:
					continue
				var f := clampf((float(i) + 0.5 + 0.6 * sin(float(j) * 2.3 + float(i) * 1.7)) / float(cols), 0.02, 0.98)
				l.at.append(q)
				l.plot.append(p)
				l.sow.append(lerpf(SOW[p].x, SOW[p].y, f))
				l.cut.append(lerpf(CUT[p].x, CUT[p].y, f))
	for k in NURSERY:   # sown thick as a mat, at the back of plot 0
		l.bed.append(Vector2(0.34 + 0.125 * (k % 4) + 0.02 * _h(k, 3), 0.32 + 0.105 * (k / 4) + 0.02 * _h(k, 4)))
	_lay[lvl] = l
	return l

## [height, colour, breadth] of a clump whose turns in planting and cutting are `sow` and `cut`, at point t of the batch.
## idle: an untended field stands empty. late: its plot was planted only then (the buffalo was still ploughing it).
static func look(t: float, sow: float, cut: float, idle := false, late := 0.0) -> Array:
	if idle and t <= 0.0:
		return [0.0, STRAW, 0.5]
	if t < Game.RICE_BARE:
		return [0.18 * (1.0 - t / Game.RICE_BARE), STRAW.darkened(0.15), 0.75]   # last season's stubble going under
	var planted := maxf(Game.RICE_BARE + sow * (Game.RICE_SET - Game.RICE_BARE), late)
	if t < planted:
		return [0.0, STRAW, 0.5]   # not planted yet
	if t >= Game.RICE_CUT and cut <= (t - Game.RICE_CUT) / (0.985 - Game.RICE_CUT):
		return [0.18, STRAW, 0.75]   # cut
	var grown := smoothstep(planted, maxf(Game.RICE_TALL, planted + 0.22), t)   # (a plot planted late catches up)
	var ripe := smoothstep(Game.RICE_GOLD - 0.14 + 0.05 * cut, Game.RICE_GOLD - 0.01 + 0.04 * cut, t)   # plot after plot turns
	var col := SEEDLING.lerp(YOUNG, smoothstep(0.0, 0.2, grown)).lerp(GREEN, smoothstep(0.25, 0.75, grown)).lerp(GOLD, ripe)
	return [lerpf(0.4, 1.1, grown), col, lerpf(0.5, 1.0, grown) + 0.06 * ripe]

static func _xf(k: int, p: Vector2, h: float, wide: float, lean := 0.0) -> Transform3D:
	if h <= 0.01:
		return Transform3D(Basis.from_scale(Vector3.ONE * 0.0005), Vector3(p.x, WATER_Y - 0.01, p.y))
	var bs := Basis(Vector3.UP, float(k) * 1.3).scaled(Vector3(wide, h, wide))
	if lean > 0.0:   # heavy ears: the whole field hangs one way
		bs = Basis(Vector3(1, 0, -1).normalized(), lean) * bs
	return Transform3D(bs, Vector3(p.x, WATER_Y - 0.005, p.y))

## Is plot 1 held back for the plough? (Kerbau sets it while the buffalo is in the plot.)
static func held(b: Game.Bld) -> bool:
	return b.rice != null and b.rice.has_meta("plough")

static func hold(b: Game.Bld, on: bool) -> void:
	if b.rice == null or on == held(b):
		return
	if on:
		b.rice.set_meta("plough", true)
	else:
		b.rice.remove_meta("plough")
		b.rice.set_meta("late", b.prog)   # planted as soon as the buffalo is out
	b.rice_stage = -9

static func _late(b: Game.Bld, p: int) -> float:
	if p != 1:
		return 0.0
	if held(b):
		return 9.0
	var late := float(b.rice.get_meta("late", 0.0))
	if late > b.prog + 0.001 and late < 9.0:   # that was last season
		b.rice.set_meta("late", 0.0)
		return 0.0
	return late

## Has this clump rice standing on it now (taller than stubble)?
static func stands(b: Game.Bld, k: int) -> bool:
	var l := lay(b.lvl)
	return float(look(b.prog, l.sow[k], l.cut[k], b.workers == 0 and b.prog == 0.0, _late(b, l.plot[k]))[0]) > 0.2

## Sets every clump for this point of the batch. who: people in the field (map places), round whom the rice gives way
## so that they and their hands can be seen.
static func update(b: Game.Bld, who := PackedVector2Array()) -> void:
	var mm := b.rice.multimesh
	var l := lay(b.lvl)
	if mm.instance_count != l.count():
		mm.instance_count = l.count()
	var t := b.prog
	var idle := b.workers == 0 and b.prog == 0.0
	var near := PackedVector2Array()
	if not who.is_empty():
		var inv := b.node.transform.affine_inverse()
		for p in who:
			var q := inv * Vector3(p.x, 0, p.y)
			near.append(Vector2(q.x, q.z))
	var late1 := _late(b, 1)
	var view := (Basis(Vector3.UP, -b.rot) * Vector3(0.7071, 0, 0.7071))   # toward the camera, in the field's frame
	var n := l.at.size()
	for k in n:
		var lk := look(t, l.sow[k], l.cut[k], idle, late1 if l.plot[k] == 1 else 0.0)
		var h := float(lk[0]) * (0.88 + 0.24 * _h(k, 5))
		var at := l.at[k]
		for p in near:
			var d := at - p
			# more on the camera's side of them, where the stalks would stand before the hands
			var r := d.length() - 0.12 * maxf(0.0, d.x * view.x + d.y * view.z)
			if r < 0.42:
				h *= lerpf(0.3, 1.0, smoothstep(0.12, 0.42, r))
				at += d.normalized() * (0.42 - maxf(r, 0.0)) * 0.22
		var ripe := smoothstep(Game.RICE_GOLD - 0.12, Game.RICE_GOLD, t) if h > 0.25 else 0.0
		mm.set_instance_transform(k, _xf(k, at, h, float(lk[2]), 0.2 * ripe))
		mm.set_instance_color(k, (lk[1] as Color).darkened(0.1 * _h(k, 6)))
	for k in l.bed.size():
		mm.set_instance_transform(n + k, _xf(k + 7, l.bed[k], bed_height(t, idle, k, l.bed.size()), 0.3))
		mm.set_instance_color(n + k, SEEDLING.lightened(0.08 * _h(k, 8)))
	for k in SHEAVES.size():
		var bs := Basis(Vector3.UP, float(k) * 2.1).scaled(Vector3(0.5, -0.62, 0.5))   # a clump head down: bound at the top, spread at the foot
		mm.set_instance_transform(n + l.bed.size() + k, Transform3D(bs, Vector3(SHEAVES[k].x, WATER_Y + 0.215, SHEAVES[k].y)) if sheaf_up(t, idle, k) else _xf(0, SHEAVES[k], 0.0, 1.0))
		mm.set_instance_color(n + l.bed.size() + k, GOLD.lerp(STRAW, 0.4))

## The nursery bed: sown thick while the last rice is cut, pulled up bundle by bundle for the planting. Height of seedling k of n.
static func bed_height(t: float, idle: bool, k: int, n: int) -> float:
	if idle:
		return 0.0
	if t > 0.93:
		return 0.28 * smoothstep(0.93, 1.0, t)
	if t < Game.RICE_SET and float(k) / n >= (t - Game.RICE_BARE) / (SOW[0].x * (Game.RICE_SET - Game.RICE_BARE)):
		return 0.28 + 0.1 * clampf(t / Game.RICE_BARE, 0.0, 1.0)
	return 0.0

## Sheaves stand up to dry where the rice is cut, and are carried home when the batch is done.
static func sheaf_up(t: float, idle: bool, k: int) -> bool:
	return not idle and (t - Game.RICE_CUT) / (0.985 - Game.RICE_CUT) > 0.12 + 0.86 * float(k) / SHEAVES.size()

## [height, colour, breadth] of clump k of this field now.
static func clump(b: Game.Bld, k: int) -> Array:
	var l := lay(b.lvl)
	return look(b.prog, l.sow[k], l.cut[k], b.workers == 0 and b.prog == 0.0, _late(b, l.plot[k]))
