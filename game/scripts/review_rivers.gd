class_name ReviewRivers
extends RefCounted
## Longboats on the rivers of Borneo, lighters at the Harbour.

## A plot for a landing whose boat has a good round: the longest one there is (not beside a bridge or in a pond).
static func landing_plot(g: Game) -> Vector2i:
	var t := g.terrain
	var probe := BoatTrips.new()
	var off := BoatTrips.land_off(t)
	for b in g.blds:
		if b.id in Solid.ON_WATER:
			off.append([Rect2(b.i, b.j, b.w(), b.d()).grow(2.0)])
	var l: Array = []
	for j in range(2, Terrain.N - 3):
		for i in range(2, Terrain.N - 3):
			if (i + j) % 2 == 1 or g.can_place("pangkalan", i, j) != "":
				continue
			var dir := t.near_water(i, j, 2, 2)
			if dir == Vector2i.ZERO:
				continue
			var bt := BoatTrips.Boat.new()
			bt.long = str(Terrain.site()["id"]) in BoatTrips.RIVERS
			var turn := Transform3D(Basis(Vector3.UP, atan2(float(dir.x), float(dir.y))), Vector3.ZERO)
			turn.origin = Vector3(i + 1.0, 0, j + 1.0) - turn.basis * Vector3(1.0, 0, 1.0)
			var w := turn * (BoatTrips.BERTH + Vector3(0, 0, BoatTrips.LONG_BERTH if bt.long else 0.0))
			bt.berth = Vector2(w.x, w.z)
			bt.berth_yaw = BoatTrips._yaw(Vector2(dir))
			var out := bt.berth + Vector2(dir) * 1.4
			if Terrain.water_dist(w.x, w.z) > -0.7 or not probe._clear(out, off):
				continue
			var near := 9.0
			for b: Vector2i in t.bridge:
				near = minf(near, Vector2(b).distance_to(bt.berth))
			l.append([minf(near, 9.0) + minf(3.0, -Terrain.water_dist(out.x, out.y)) + 0.01 * i, Vector2i(i, j), bt])
	l.sort_custom(func(a: Array, b: Array) -> bool: return float(a[0]) > float(b[0]))
	var best := Vector2i(-1, -1)
	var most := 0.0
	var tried := 0
	for e: Array in l:
		if tried >= 6 or (best.x >= 0 and Vector2(best).distance_to(Vector2(e[1])) < 6.0):
			continue
		tried += 1
		var bt: BoatTrips.Boat = e[2]
		probe._plan_rounds(bt, off)
		var all := 0.0
		for r: PackedVector2Array in bt.rounds:
			all += minf(BoatTrips._length(r), 9.0)
		if all > most:
			most = all
			best = e[1]
	probe.free()
	return best
