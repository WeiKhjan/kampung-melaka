class_name Bengoh
extends RefCounted
## Banjaran Bengoh, the mountains of Padawan in Sarawak (Terrain.SITES "bengoh"): its peaks and woods, and what stands there.

const K := Terrain.K

## The higher tops behind the villages.
static func peaks(x: float, z: float) -> float:
	var h := 0.0
	for p: Array in Terrain.site()["peaks"]:
		var q := Vector2(x - p[0], z - p[1])
		var r := q.length() / float(p[2]) * (1.0 + 0.1 * sin(atan2(q.y, q.x) * 5.0 + p[0]))
		if r < 1.0:
			var u := 1.0 - r
			h = maxf(h, float(p[3]) * u * u * (1.0 + 0.8 * u) / 1.8)
	return h

## How deep in the woods a point is (Terrain.forest).
static func woods(x: float, z: float) -> float:
	var u := x / K
	var w := z / K
	var f := K * maxf(5.0 + 0.5 * sin(u * 0.7) - w, maxf(4.6 + 0.6 * sin(w * 0.6) - u, u - 45.0 - 0.6 * sin(w * 0.8)))
	return minf(f, rim(x, z))

## The rims stay open, so that one sees into the valleys: a tree on this side of one would hide it.
static func rim(x: float, z: float) -> float:
	return minf(minf(Gorge.dist(x, z) - 0.9, Gorge.dist(x - 1.3, z - 1.3) - 0.9), Terrain.N - 1.6 - x)

static func build(t: Terrain) -> void:
	pass
