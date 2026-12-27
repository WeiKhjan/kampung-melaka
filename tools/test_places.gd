extends SceneTree
## Every place keeps the rules written above Terrain.SITES: room to build in one piece round the palace, free ground
## for the first two buildings, tin that can be walked to, bridges that lie on water, forest for timber.
##   godot --headless --path game --script ../tools/test_places.gd

const NEED := 900      # buildable tiles within reach of the palace
const NEED_BOATS := 200   # ... where the land lies in pieces and the rest is reached by boat

var failures := 0

func _check(ok: bool, what: String) -> void:
	if not ok:
		print("  FAIL  %s" % what)
		failures += 1

func _initialize() -> void:
	var n := Terrain.N
	# a new kampung begins in the jungle: round its palace there is a glade to build the first things in
	Terrain.wild_on = true
	for site in Terrain.SITES.size():
		Terrain.use_site(site)
		var s0: Dictionary = Terrain.site()
		var t0 := Terrain.new()
		for e: Array in [["istana", s0["istana"]], ["rumah", s0["rumah"]]]:
			var def0: Dictionary = D.B[e[0]]
			for dj in int(def0["d"]):
				for di in int(def0["w"]):
					_check(t0.buildable(int(e[1][0]) + di, int(e[1][1]) + dj), "%s, in the jungle: the %s cannot stand at %s" % [s0["id"], e[0], e[1]])
		var glade := 0
		for dj in range(-12, 16):
			for di in range(-12, 16):
				glade += 1 if t0.buildable(int(s0["istana"][0]) + di, int(s0["istana"][1]) + dj) else 0
		_check(glade >= 120, "%s, in the jungle: only %d buildable tiles in the glade round the palace" % [s0["id"], glade])
		t0.free()
	# the rules of the places themselves are for the land once it is open country
	Terrain.wild_on = false
	for site in Terrain.SITES.size():
		Terrain.use_site(site)
		var s: Dictionary = Terrain.site()
		var id: String = s["id"]
		var t := Terrain.new()
		# the palace and the first house stand on free ground
		for e: Array in [["istana", s["istana"]], ["rumah", s["rumah"]]]:
			var def: Dictionary = D.B[e[0]]
			for dj in int(def["d"]):
				for di in int(def["w"]):
					_check(t.buildable(int(e[1][0]) + di, int(e[1][1]) + dj), "%s: the %s cannot stand at %s" % [id, e[0], e[1]])
		# everything a villager can walk to from the palace gate
		var seen := {}
		var todo: Array[Vector2i] = [Vector2i(int(s["istana"][0]) - 1, int(s["istana"][1]))]
		seen[todo[0]] = true
		var room := 0
		var trees := 0
		while not todo.is_empty():
			var c: Vector2i = todo.pop_back()
			if t.buildable(c.x, c.y):
				room += 1
			if t.tile(c.x, c.y) == Terrain.JUNGLE:
				trees += 1
			for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				var q := c + d
				if q.x >= 0 and q.y >= 0 and q.x < n and q.y < n and not seen.has(q) and t.walkable(q.x, q.y):
					seen[q] = true
					todo.append(q)
		var need := NEED_BOATS if Terrain.boats() else NEED
		_check(room >= need, "%s: %d buildable tiles within reach of the palace, %d are wanted" % [id, room, need])
		if Terrain.boats():   # the whole land counts, since boats reach it
			room = 0
			trees = 0
			for j in n:
				for i in n:
					room += 1 if t.buildable(i, j) else 0
					trees += 1 if t.tile(i, j) == Terrain.JUNGLE else 0
			_check(room >= NEED, "%s: %d buildable tiles in all, %d are wanted" % [id, room, NEED])
		_check(trees >= 60, "%s: only %d tiles of forest within reach" % [id, trees])
		# tin: each deposit lies beside ground that can be walked to (boats: beside any land at all)
		for o: Array in s["ore"]:
			var near := false
			for dj in range(-1, 3):
				for di in range(-1, 3):
					var q := Vector2i(int(o[0]) + di, int(o[1]) + dj)
					if seen.has(q) or (Terrain.boats() and t.walkable(q.x, q.y)):
						near = true
			_check(near, "%s: nobody can walk to the tin at %s" % [id, o])
		for b: Array in s["bridges"]:
			var wet := 0
			for i in range(int(b[1]), int(b[2])):
				if t.bridge.has(Vector2i(i, int(b[0]))):
					wet += 1
			_check(wet >= 1, "%s: the bridge in row %d crosses no water" % [id, b[0]])
		# open water in the south for the harbour and the ships
		var sea := 0
		for i in n:
			if t.tile(i, n - 2) == Terrain.WATER:
				sea += 1
		_check(sea > n * 0.9, "%s: the south is not open water" % id)
		print("%-14s room %4d  forest %4d  tin %d" % [id, room, trees, (s["ore"] as Array).size()])
		t.free()
	print("Place checks finished with %d failures" % failures)
	quit(1 if failures > 0 else 0)
