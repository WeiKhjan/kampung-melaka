class_name PassRow
extends RefCounted
## A THING PASSES ALONG A ROW: one cup, a bowl, a lamp, a letter goes from hand to hand along people who sit or stand
## side by side (or round a mat). It is the thing that is led, along a smooth way from one person's front to the point
## between two of them and on; the hands of both are told where it is. So hands and thing always meet, whoever is in the
## row, big or small, on their feet or on the floor, and giver and taker both have hold of it for a moment.
##
##   var row := PassRow.new(self, ["headman", "aunt", "uncle"])        # in a Staged.Tale: its roles, in order
##   row.send(cup, 90.0, {"hold": 1.4, "does": {"aunt": "touch", "uncle": "sip"}})
##   in the score they are at "row_pass" meanwhile ([90.0, "row_pass", {"seat": "floor"}]); in stage(c, dt): row.lead(c)
##
## send(thing, second, how):  `thing` is a node of the story (Tale.put), its origin where it is held, +y up.
##   "from", "to"  the first and the last role (default: the whole row). It may go either way.
##   "hold"        seconds with each (default 0.5); "holds": {role: seconds} for some
##   "does"        what each does with it: "" hands it on; "sip" lifts it to the lips; "touch" only bows the head over it
##   "all"         the same for everybody not named in "does"
##   "give"        seconds a hand-over takes (default 0.8)
##   "start", "stop"  points of the yard (Vector3) it is taken up from, and set down at. Without them it begins and
##                 ends in somebody's hands
##   "ready"       from this second on it stands at its start and can be seen (default: from the beginning)
##   "by": true    `second` is when it has arrived, however many hands it goes through, and not when it sets out
## Several things may be on their way at once, a few people apart. Whoever is missing (a small kampung) is passed over.
## holder(c) says who has it, over(k) when it is through; every picture follows from the second alone (Tale.jump).

const AT := ["row_pass", "road_drink"]   # (the second: with a load on the shoulders or the head, one hand is free)
const GIVE := 0.8
const LEAD := 16.0     # so long before it is due they are counted
const UP := 0.7        # taking up and setting down
const NEAR_Z := 0.158  # how far before the body it is held
const LOW := 0.178     # how high, by somebody on the floor...
const HIGH := 0.232    # ...and by somebody on their feet

class Run:
	var node: Node3D
	var t0 := 0.0
	var o := {}
	var who: Array[String] = []
	var from: Array[float] = []    # second at which each has it to themselves
	var till: Array[float] = []    # ...and begins to hand it on
	var done := 0.0
	var known := false

var tale: Staged.Tale
var row: Array = []
var runs: Array[Run] = []
var eyes := true                   # those near it follow it with their eyes

func _init(t: Staged.Tale, roles: Array) -> void:
	tale = t
	row = roles

func send(thing: Node3D, second: float, how := {}) -> int:
	var n := Run.new()
	n.node = thing
	n.t0 = second
	n.o = how
	runs.append(n)
	thing.visible = false
	return runs.size() - 1

## The people it goes through and when. Asked for when it sets out: by then it is known who has come.
func _plan(n: Run) -> void:
	var a := maxi(row.find(n.o.get("from", row[0])), 0)
	var b := row.find(n.o.get("to", row[-1]))
	if b < 0:
		b = row.size() - 1
	n.who.clear()
	n.from.clear()
	n.till.clear()
	var t := n.t0 + (UP if n.o.has("start") else 0.0)
	var holds: Dictionary = n.o.get("holds", {})
	for k in absi(b - a) + 1:
		var r: String = row[a + k * signi(b - a)]
		if tale.part(r) == null:
			continue
		if not n.who.is_empty():
			t += float(n.o.get("give", GIVE))
		n.who.append(r)
		n.from.append(t)
		t += float(holds.get(r, n.o.get("hold", 0.5)))
		n.till.append(t)
	n.done = t + (UP if n.o.has("stop") else 0.0)
	n.known = not n.who.is_empty()
	if n.known and n.o.get("by", false):
		var d := n.t0 - n.done
		n.t0 += d
		n.done += d
		for q in n.who.size():
			n.from[q] += d
			n.till[q] += d

func over(k: int) -> float:
	if not runs[k].known:
		_plan(runs[k])
	return runs[k].done

## Who has it at second c ("" nobody, or it is between two).
func holder(k: int, c: float) -> String:
	var n := runs[k]
	for q in n.who.size():
		if c >= n.from[q] and c <= n.till[q]:
			return n.who[q]
	return ""

# ---------- where things are ----------

func _at(p: Festival.Part, y: float, z: float, x := 0.0) -> Vector3:
	return p.u.node.transform * Vector3(x, y, z)

func _front(p: Festival.Part) -> Vector3:
	return _at(p, LOW if p.seat != "" else HIGH, NEAR_Z)

func _lips(p: Festival.Part) -> Vector3:
	return _at(p, (0.37 - AnimsMat.KNEES if p.seat != "" else 0.37) - 0.004, 0.163)

func _meet(a: Festival.Part, b: Festival.Part) -> Vector3:
	var p := _front(a)
	var q := _front(b)
	var ahead := (a.u.node.transform.basis.z.normalized() + b.u.node.transform.basis.z.normalized()) * 0.5
	return (p + q) * 0.5 + ahead * 0.036 + Vector3(0, 0.006, 0)

static func _arc(a: Vector3, b: Vector3, w: float, h := 0.012) -> Vector3:
	return a.lerp(b, w) + Vector3(0, sin(PI * w) * h, 0)

## Leads everything for second c: call it at the end of stage().
func lead(c: float) -> void:
	var on := {}      # role -> [how firmly, where, tipped, bow]
	var seen := {}    # role -> [how near, where]
	for n in runs:
		if not n.known and c > n.t0 - (LEAD if n.o.get("by", false) else 0.0):
			_plan(n)
		if c < n.t0:
			n.node.visible = n.o.has("start") and c >= float(n.o.get("ready", -1.0))
			if n.o.has("start"):
				n.node.position = n.o["start"]
			continue
		if not n.known:
			continue
		n.node.visible = c < n.done or n.o.has("stop") or n.o.get("stays", false)
		_one(n, minf(c, n.done), on, seen, c < n.done)
	for r: String in row:
		var p := tale.part(r)
		if p == null or not p.anim in AT or p.mode != Festival.AT:
			continue
		var rig: Anim.Rig = p.u.node.get_meta(&"rig")
		if on.has(r):
			var e: Array = on[r]
			rig.cue = Vector3(0, e[0], float(e[2]) - float(e[3]))
			rig.cue2 = p.u.node.transform.affine_inverse() * (e[1] as Vector3)
		else:
			rig.cue = Vector3.ZERO
			rig.cue2 = Vector3(0, LOW if p.seat != "" else HIGH, NEAR_Z)
		if eyes and seen.has(r):
			Chars.look(p.u.node, (seen[r][1] as Vector3) + Vector3(0, 0.1, 0))   # (a little over it: the face stays to be seen)

func _one(n: Run, c: float, on: Dictionary, seen: Dictionary, live: bool) -> void:
	var last := n.who.size() - 1
	var at := Vector3.ZERO
	var tip := 0.0
	var turn := 0.0
	var mine := 0
	for q in n.who.size():
		var p := tale.part(n.who[q])
		if p == null:   # (gone home in the middle of it: it goes on from where they sat)
			continue
		var a := n.from[q]
		var b := n.till[q]
		var end: float = n.from[q + 1] if q < last else n.done
		if c > end and q < last:
			continue
		mine = q
		turn = p.u.node.rotation.y
		if c < a:   # (only the first: it is being taken up)
			var w := smoothstep(0.35, 1.0, (c - n.t0) / maxf(a - n.t0, 0.01))
			at = _arc(n.o["start"], _front(p), w, 0.02) if n.o.has("start") else _front(p)
			_hold(on, p, n.who[q], smoothstep(0.0, 0.35, (c - n.t0) / maxf(a - n.t0, 0.01)), at, 0.0, 0.0)
		elif c <= b:
			at = _front(p)
			var bow := 0.0
			var u := (c - a) / maxf(b - a, 0.01)
			match str((n.o.get("does", {}) as Dictionary).get(n.who[q], n.o.get("all", ""))):
				"sip":
					var w := Anim.hill(u, 0.08, 0.4, 0.68, 0.96)
					tip = smoothstep(0.7, 1.0, w)
					at = at.lerp(_lips(p), w)
				"touch":
					bow = Anim.hill(u, 0.1, 0.4, 0.6, 0.95)
					at += Vector3(0, 0.03 * bow, 0)
			_hold(on, p, n.who[q], 1.0, at, tip, bow)
		elif q < last:
			var to := tale.part(n.who[q + 1])
			if to == null:
				at = _front(p)
			else:
				var u := (c - b) / maxf(end - b, 0.01)
				var m := _meet(p, to)
				at = _arc(_front(p), m, smoothstep(0.0, 0.46, u)) if u < 0.5 else _arc(m, _front(to), smoothstep(0.54, 1.0, u))
				_hold(on, p, n.who[q], 1.0 - smoothstep(0.55, 0.85, u), at, 0.0, 0.5 * Anim.hill(u, 0.3, 0.5, 0.6, 0.9))
				_hold(on, to, n.who[q + 1], smoothstep(0.08, 0.42, u), at, 0.0, 0.0)
				turn = lerp_angle(turn, to.u.node.rotation.y, smoothstep(0.4, 0.8, u))
		else:
			var u := (c - b) / maxf(end - b, 0.01)
			at = _arc(_front(p), n.o["stop"], smoothstep(0.0, 0.7, u), 0.02) if n.o.has("stop") else _front(p)
			_hold(on, p, n.who[q], 1.0 - smoothstep(0.7, 1.0, u) if n.o.has("stop") else 1.0, at, 0.0, 0.0)
		break
	n.node.position = at
	n.node.rotation = Vector3(0, turn, 0)
	if tip > 0.0:   # the far edge goes up
		n.node.basis = Basis(Vector3.UP, turn) * Basis(Vector3.RIGHT, -0.85 * tip)
	n.node.scale = Vector3.ONE * float(n.o.get("size", 1.0))
	if not live:
		return
	for q in n.who.size():
		var d := absi(q - mine)
		if d < 4 and (not seen.has(n.who[q]) or int(seen[n.who[q]][0]) > d):
			seen[n.who[q]] = [d, at]

func _hold(on: Dictionary, p: Festival.Part, r: String, w: float, at: Vector3, tip: float, bow: float) -> void:
	if p != null and w > 0.001 and (not on.has(r) or float(on[r][0]) < w):
		on[r] = [w, at, tip, bow]
