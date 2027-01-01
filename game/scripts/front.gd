class_name Front
extends RefCounted
## So that what the player's own villager does can be seen. Whoever does something at a building used to turn to its middle,
## and since one mostly comes up to a building from the camera's side, that showed their back. Now, for the one who is walked
## and only for them:
##  - a deed without a place of its own is done at the building's front, a step outside the edge that faces the camera,
##    looking along that front and a little towards it: three-quarters to us, the building at their side (place());
##  - whatever they do, they turn no further from the camera than can still be seen: face and hands from the front or
##    three-quarters when standing free, in profile at the most where they hold on to something (turn()).
## Left as they are: walking itself, greeting and talking (the two look at each other), a seat on a chair or over an edge
## (the seat says which way), and a bow of respect, which goes to whom it is meant for.

const CAM := Vector2(0.70711, 0.70711)   # the way from the land to the camera as the view usually lies (CamRig.DIR; CamRig.toward: as it lies now)
const OPEN := deg_to_rad(60.0)           # standing free: no further from the camera than this
const SIDE := deg_to_rad(84.0)           # hands on something, a line in the water, sitting on the floor: profile at the most
const KEEP := ["bow_low"]                # these keep the direction they are meant for
const OUT := 0.24                        # how far outside the edge of the building one stands
const NEAR := 1.7                        # no further to go for it than this
static var off := false                  # checks: as it was, for pictures to compare

## The way `d`, turned no further from the camera than `most`: the shortest way round, so that what was at hand stays at their side.
static func turn(d: Vector2, most: float) -> Vector2:
	var cam := CamRig.usual()   # the way from the land to the camera, on the ground
	var ang := cam.angle_to(d)
	if absf(ang) <= most:
		return d
	return cam.rotated(most if ang >= 0.0 else -most) * d.length()

## Asked by Agents._face for the one in the player's hand: which way they turn, when they want to turn to `d`.
static func face(w, u: Agents.Unit, d: Vector2) -> Vector2:
	if off or Eyes.on or w.who != u or w.mode != "walk" or w.act == "" or u.walking or u.gr > 0.0:
		return d
	if w.get("play") != null:   # a game that is played chooses its own way to look
		return d
	match w.act:
		"deed":
			if w._deed.get("anim", "") in KEEP:
				return d
			if u.seat != "":
				return turn(d, SIDE) if u.seat == "floor" else d
			return turn(d, OPEN)
		"sit", "eat", "tuak":
			return turn(d, SIDE) if not w._seat.is_empty() and w._seat[3] == "floor" else d
		"pick", "pet", "join":
			return turn(d, OPEN)
		"work":
			return turn(d, SIDE) if u.seat == "" or u.seat == "floor" else d
		"fish":
			return turn(d, SIDE)
	return d

## Where a deed that has no place of its own is done: [where, height, which way to look, ""], or [] for "just here".
static func place(w, b: Game.Bld, u: Agents.Unit, d: Dictionary) -> Array:
	if off or d.get("anim", "") in KEEP or b.mesh == null:
		return []
	var r := Rect2(b.i, b.j, b.w(), b.d())
	if r.grow(-0.05).has_point(u.pos):   # in a yard or a hall: where they stand, turned so as to be seen
		return []
	var best := NEAR
	var out: Array = []
	var n := maxi(2, int(maxf(r.size.x, r.size.y) / 0.3))
	# the two edges that face the camera: [the way out of the building there, which way to look: along it and a little back to it]
	var cam := CamRig.usual()
	var edges: Array = []
	for o: Vector2 in [Vector2(1, 0), Vector2(0, 1), Vector2(-1, 0), Vector2(0, -1)]:
		var along := Vector2(o.y, o.x) if o.x + o.y > 0.0 else Vector2(-o.y, -o.x)
		along = along if along.dot(cam) >= 0.0 else -along
		if o.dot(cam) > 0.38:
			edges.append([o, along - o * 0.3])
	for k in n + 1:
		var t := float(k) / n
		for e: Array in edges:
			var o: Vector2 = e[0]
			var q := Vector2(lerpf(r.position.x + 0.15, r.end.x - 0.1, t), lerpf(r.position.y + 0.15, r.end.y - 0.1, t))
			if o.x != 0.0:
				q.x = r.end.x + OUT if o.x > 0.0 else r.position.x - OUT
			else:
				q.y = r.end.y + OUT if o.y > 0.0 else r.position.y - OUT
			var far := q.distance_to(u.pos)
			if far >= best:
				continue
			var other: Game.Bld = w.g.occ.get(w.a._tile(q))
			if other != null and other != b and other.id != "jalan":   # somebody else's ground
				continue
			var y = w.stand(q, u.lift)
			if y < -0.5 or absf(y - u.lift) > 0.12 or w._room(q, e[1], u.lift) < -0.5:
				continue
			if not _clear(w, u.pos, q, u.lift):
				continue
			best = far
			out = [q, y, (e[1] as Vector2).normalized(), ""]
	return out

## Can one walk straight from a to b?
static func _clear(w, from: Vector2, to: Vector2, y: float) -> bool:
	var n := maxi(1, int(from.distance_to(to) / 0.12))
	for k in range(1, n):
		if w.stand(from.lerp(to, float(k) / n), y) < -0.5:
			return false
	return true
