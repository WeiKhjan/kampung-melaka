class_name ReviewClose
extends RefCounted
## What one sees when one stands right before people (tools, never in play).

static func probe(m: Node) -> void:
	var g: Game = m.game
	g.sky.speed = 0.0
	g.sky.t = 0.5
	var w: Game.Bld = null
	for b in g.blds:
		if b.id == "wakaf":
			w = b
	print("PROBE wakaf ", w)
	if w == null:
		return
	m.rig.target = Vector3(w.i + 1, 0, w.j + 1)
	m.rig.zoom = 5.0
	var seen := {}
	Solid.of(w)
	while not Solid.of(w).ready:
		Solid.work(1000.0)
	var gr := Solid.of(w)
	print("grid ", gr.ready, " ", gr.w, "x", gr.h, " door ", g.agents._local(w, g.door(w)))
	for z in range(-4, gr.h + 2):
		var l := "%3d " % z
		for x in range(-4, gr.w + 4):
			var c := Vector2i(x, z)
			var lv := gr.level[(z + Solid.ROUND) * gr.gw + x + Solid.ROUND] if x >= -Solid.ROUND and z >= -Solid.ROUND else 0.0
			l += ("#" if gr.star.is_in_boundsv(c) and gr.star.is_point_solid(c) else " ") + ("%02d" % int(lv * 100.0) if lv >= 0.0 else "--")
		print(l)
	print("way ", Solid.way(gr, g.agents._local(w, g.door(w)), Vector2(0.8, 2.02)))
	for k in 1200:
		if k % 100 == 0:
			for u: Agents.Unit in g.agents.folk:
				if u.state == "idle" and u.visit == null and randf() < 0.4 and u.role == "villager":
					var f: int = g.agents._free_spot(w)
					if f >= 0:
						g.agents._claim(u, w, f)
						g.agents._walk_in(u, true)
						break
		g.fest._process(0.05)
		Solid.work()
		g.agents.tick(0.05)
		for l: Array in g.agents._everyone:
			for u: Agents.Unit in l:
				var q: Vector2 = g.agents._local(w, u.pos)
				if absf(q.x - 1.0) < 0.7 and q.y > 0.9 and q.y < 2.9 and absf(u.node.position.y - 0.265) > 0.03:
					var rig: Anim.Rig = u.node.get_meta(&"rig") if u.node.has_meta(&"rig") else null
					var key := "%s %s sit=%s seat=%s led=%s near=%s seen=%s" % [u.state, "", rig.sit if rig != null else -9, u.seat, u.led, u.near, u.seen]
					var h := snappedf(u.node.position.y - g.terrain.walk_y(u.pos.x, u.pos.y), 0.01)
					key += " y=%.2f sl=%.2f lift=%.2f gy=%.2f" % [snappedf(u.node.position.y, 0.1), snappedf(u.sl, 0.1), u.lift, snappedf(u.gy, 0.1)]
					if not seen.has(key):
						seen[key] = [k, u.serial, q]
						if seen.size() < 90:
							print(k, " ", u.serial, " ", q, " ", key)
