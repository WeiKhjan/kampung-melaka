class_name Skyline
extends RefCounted
## How high the land rises, in the map and beyond its edge, as the eye meets it: for the view that has been turned round
## (CamRig.spin). In the usual view the hills lie behind; turned, they come between the camera and the place one looks at.
## From here the camera learns how steeply it has to look down to see that place over them (over), and how far before it the
## first hill stands that is in the picture (reach).
## Nobody asks as long as the view is the usual one: it is worked out when it is turned for the first time, from the ground
## as it has been laid (no height is reckoned twice).

const FINE := 2                # cells to a tile, in the map
const W := Terrain.N * FINE
const STEP := 0.75             # along the line of sight (tiles)...
const FAR := 42.0              # ...so far
const ROOM := 0.3              # the line passes so high over the hills
const WOOD := 3.5              # the trees on a hill, for the picture's sake

var t: Terrain
var _in := PackedFloat32Array()      # the highest ground in each cell of the map
var _top := 0.0                      # and the highest of all

func _init(land: Terrain) -> void:
	t = land

func _build() -> void:
	_in.resize(W * W)
	_in.fill(-20.0)
	for e: Array in t._ground.values():
		var v: PackedVector3Array = e[1]
		for k in (Terrain.CHUNK * Terrain.RES + 1) * (Terrain.CHUNK * Terrain.RES + 1):   # (after these come the cut sides)
			var p := v[k]
			var c := mini(int(p.z * FINE), W - 1) * W + mini(int(p.x * FINE), W - 1)
			if p.y > _in[c]:
				_in[c] = p.y
	# the rocks that stand on the ground as models: a wall in the north, or hills each by itself
	if Terrain.site_id in [1, 5]:
		for j in int(9.0 * Terrain.K * FINE):
			for i in W:
				_put(i, j, t.rock_h((i + 0.5) / FINE, (j + 0.5) / FINE))
	for r: Vector4 in t.rocks:
		for j in range(maxi(0, int((r.y - r.z * 1.3) * FINE)), mini(W, int((r.y + r.z * 1.3) * FINE) + 1)):
			for i in range(maxi(0, int((r.x - r.z * 1.3) * FINE)), mini(W, int((r.x + r.z * 1.3) * FINE) + 1)):
				_put(i, j, r.w * smoothstep(r.z * 1.25, r.z * 0.6, Vector2((i + 0.5) / FINE - r.x, (j + 0.5) / FINE - r.y).length()))
	for h in _in:
		_top = maxf(_top, h)
	_top = maxf(_top, Outland.TOP) + ROOM

func _put(i: int, j: int, h: float) -> void:
	if h > _in[j * W + i]:
		_in[j * W + i] = h

## How high it is there, in the map or beyond it.
func high(x: float, z: float) -> float:
	var n := float(Terrain.N)
	var o := maxf(maxf(-x, x - n), maxf(-z, z - n))
	if o > 0.0 and t.outland != null and t.outland.ready_:
		if o >= 1.0:
			return t.outland.about(x, z)
		var b := Vector2(clampf(x, 0.0, n), clampf(z, 0.0, n))   # (over the first tile from the one to the other)
		return lerpf(high(b.x, b.y), t.outland.about(x + signf(x - b.x) * (1.0 - o), z + signf(z - b.y) * (1.0 - o)), o)
	var u := clampf(x * FINE - 0.5, 0.0, W - 1.001)
	var w := clampf(z * FINE - 0.5, 0.0, W - 1.001)
	var i := int(u)
	var j := int(w)
	var c := j * W + i
	return lerpf(lerpf(_in[c], _in[c + 1], u - i), lerpf(_in[c + W], _in[c + W + 1], u - i), w - j)

## How steep the view has to be (a tangent) for the land at p, and what lies `wide` tiles to either side of it, to be seen from
## that side (`way`: on the ground, toward the camera). Never less than `least`.
func over(p: Vector2, way: Vector2, wide: float, least: float) -> float:
	if _in.is_empty():
		_build()
	var side := Vector2(-way.y, way.x)
	var n := Terrain.N - 0.5
	var out := least
	for u: float in ([0.0, -wide, wide] if wide > 0.0 else [0.0]):
		var q := (p + side * u).clamp(Vector2(0.5, 0.5), Vector2(n, n))
		var y := t._look_h(q.x, q.y)
		var s := 1.0
		while s < FAR and out * s < _top - y:   # (beyond that nothing is high enough)
			var h := high(q.x + way.x * s, q.y + way.y * s) - y
			if h > 0.0:
				out = maxf(out, (h + ROOM * smoothstep(0.2, 1.0, h)) / s)
			s += STEP
	return out

## How far before the place looked at, along the line of sight, the first ground stands that is in the picture: the camera must
## begin to see there (DaySky._fit_shadows). d: the direction to the camera, tall: the height of the picture in tiles.
func reach(p: Vector3, d: Vector3, tall: float, wide: float) -> float:
	if _in.is_empty():
		_build()
	var flat := Vector2(d.x, d.z)
	var c := flat.length()
	var way := flat / c
	var side := Vector2(-way.y, way.x)
	var out := 0.0
	for u: float in [-0.5, -0.25, 0.0, 0.25, 0.5]:
		var q := Vector2(p.x, p.z) + side * u * wide
		var s := 1.0
		while s < FAR and (_top + WOOD - p.y) * c - s * d.y > tall * -0.5:
			var h := high(q.x + way.x * s, q.y + way.y * s) - p.y
			if h > 0.0:
				h += WOOD * smoothstep(0.3, 2.0, h)
			if h * c - s * d.y > tall * -0.5:   # (it stands higher than the lower edge of the picture)
				out = maxf(out, s * c + h * d.y)
			s += STEP * 2.0
	return out
