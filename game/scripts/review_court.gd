class_name ReviewCourt
extends RefCounted
## The court on feast days, for pictures and for its check (--check=court).

## One piece of a sheet (Sheet, "e:"): the elephant after so many seconds of something, the litter, a comparison of sizes.
static func piece(it: String) -> Array:
	var p := it.split(":")
	var doing := p[1] if p.size() > 1 else "stand"
	var secs := float(p[2]) if p.size() > 2 else 1.0
	var way := PI * (float(p[3]) if p.size() > 3 else 0.75)
	match p[0]:
		"gajah":
			var n := Node3D.new()
			var e := Elephant.new()
			n.add_child(e.root)
			e.root.rotation.y = way
			elephant(e, doing, secs)
			e.root.position = Vector3.ZERO
			return [n, 1.9, 1.5, "e:" + it, "centre"]
		"size":
			var n := Node3D.new()
			var e := Elephant.new()
			n.add_child(e.root)
			e.dressed(false)
			elephant(e, "stand", 1.0)
			e.root.rotation.y = PI * 0.6
			var k := PenBeast.Rig.new(PenBeast.SIZE)
			var kn := Node3D.new()
			kn.add_child(k.root)
			for i in 10:
				k.pose(0.03)
			kn.position = Vector3(1.0, 0, -1.0)
			kn.rotation.y = PI * 0.6
			n.add_child(kn)
			var v := Chars.make("petani", 0)
			Chars.pose(v, "idle", 0.4)
			v.position = Vector3(-0.75, 0, 0.95)
			v.rotation.y = PI * 0.25
			n.add_child(v)
			return [n, 3.0, 2.0, "e:" + it, "centre"]
	var mi := MeshInstance3D.new()
	mi.mesh = {"litter": RoyalThings.litter, "white": RoyalThings.white_umbrella, "yellow": RoyalThings.yellow_umbrella, "steps": RoyalThings.steps, "stick": RoyalThings.stick}[p[0]].call()
	mi.rotation.y = way
	mi.position.y = RoyalThings.FOOT if p[0] == "litter" else 0.2
	var holder := Node3D.new()
	holder.add_child(mi)
	return [holder, 1.4, 1.2, "e:" + it, "centre"]

## Lets it do something for so many seconds.
static func elephant(e: Elephant, doing: String, secs: float) -> void:
	var dt := 1.0 / 30.0
	var bare := doing in ["drink", "mouth", "spray", "greet", "bare", "barewalk"]
	e.dressed(not bare)
	if doing in ["drink", "mouth", "spray", "greet", "sniff"]:
		e.trunk_do(doing)
	e.down_to = 1.0 if doing == "kneel" else 0.0
	if doing == "rise":
		e.down_to = 1.0
		for i in 150:
			e.pose(dt)
		e.down_to = 0.0
	for i in maxi(1, int(secs / dt)):
		if doing.ends_with("walk"):
			var f := Vector3(sin(e.root.rotation.y), 0, cos(e.root.rotation.y))
			e.root.position += f * 0.27 * dt
			e.step(0.27 * dt, 0.0, dt)
		else:
			e.step(0.0, 0.0, dt)
		e.pose(dt)
