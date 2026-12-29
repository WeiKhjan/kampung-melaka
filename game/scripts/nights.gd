class_name Nights
extends RefCounted
## After dinner. On every fair night a few small things go on out of doors. They begin while everyone is still up
## and are carried on under the moon for a while after the rest have gone in, so that the night is not empty as soon
## as the lamps are lit:
##   pasangan   a husband and wife walk along the water, stop to look at it, and walk back
##   suluh      fishing by the light of a torch stuck in the bank
##   mengaji    children at their lesson before the imam, by an oil lamp
##   congkak    two at the congkak board on a mat, a child looking on
##   kelip      children among the fireflies at the water's edge
##   bintang    a family on a mat, counting stars
##   lagu       somebody plays to the water, and a few sit and listen
##   unggun     tapioca roasting in a small fire, and the talk round it
##   ronda      the night watch goes its round with a lamp and a clapper
##   anyam      women plaiting and talking by a lamp at the foot of the steps
## Nothing is counted, won or lost by any of it, and none of it goes into the chronicle: it is only there to be come
## upon. How many there are grows with the kampung; which ones, changes from night to night; rain sends everybody
## home. Not on the night of a funeral or of a great feast, which have their own.
## Owned by Festival; uses the placing of Threads (clear ground in view, a bank in view).

const KINDS := ["pasangan", "suluh", "mengaji", "congkak", "kelip", "bintang", "lagu", "unggun", "ronda", "anyam"]
const KEY := "malam"             # what Festival and the camera know these scenes by
const FIRST := 0.54              # the first begins a little after tools are down (D.WORK_END), when the lamps are lit
const LAST := 0.606              # the last to begin: everybody must still be up to be asked (D.SLEEP_AT)
const STEP := 0.016              # from one beginning to the next
const LENGTH := [0.105, 0.13]    # how long one lasts, in days (76 to 94 s at DaySky.DAY_LEN)
const END := 0.725               # and by now the last have gone in
const PER_HEAD := 9.0            # one more a night for every so many villagers...
const MOST := 5                  # ...up to this
const TUNE := {"melayu": "flute", "cina": "erhu", "india": "flute", "kadazan": "flute", "iban": "sape"}
const RIGHT := PI * 0.5
const LEFT := -PI * 0.5
const BACK := PI

var f: Festival
var g: Game
var th: Threads
var forced := ""           # --night=<kind>[,<kind>]: on from the first moment
var tonight: Array = []    # the kinds planned for tonight
var _last := {}            # kind -> day it was last on
var _walked := {}          # pid -> day they last went walking
var _t := 0.0

## A walk by the water: at every halt the walkers turn to look at it.
class Stroll extends FestActs.March:
	func _follow(p: Festival.Part, dt: float, moving: bool) -> void:
		var was := p.u.node.rotation.y
		super._follow(p, dt, moving)
		if moving or state != 1 or p.mode != Festival.MARCH:
			return
		var t := Vector2i(p.u.pos.floor())
		for q: Vector2i in [Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0), Vector2i(0, -1)]:
			if f.g.terrain.tile(t.x + q.x, t.y + q.y) == Terrain.WATER:
				p.u.node.rotation.y = lerp_angle(was, atan2(q.x, q.y), minf(1.0, dt * 3.5))
				return

func clear() -> void:
	tonight.clear()
	_last.clear()
	_walked.clear()

# ---------- the night's choice ----------

## At dawn, after the day's feast, the households' event and the day's story are known.
func new_day() -> void:
	tonight.clear()
	if forced != "":
		for k: String in forced.split(","):
			if KINDS.has(k):
				_plan(k, -0.03, 0.97)
		return
	if g.pop < 6 or not th.quiet_day() or g.run != null:   # (in a short run the night passes quickly)
		return
	var n := clampi(int(g.pop / PER_HEAD) + 1, 2, MOST)
	if not th.open_hours([0.52, 0.6]):
		n -= 1   # something larger is on this evening, and many are at it
	var can: Array = []
	for k: String in KINDS:
		if _can(k):
			can.append(k)
	can.shuffle()
	can.sort_custom(func(a: String, b: String) -> bool: return int(_last.get(a, -9)) < int(_last.get(b, -9)))   # those not seen for longest first
	var list: Array = can.slice(0, n)
	if n >= 4 and list.has("pasangan") and _couples(false).size() >= 3:
		list.append("pasangan")   # a large kampung: two pairs out, on different banks
	list.shuffle()
	for k in list.size():
		var t0 := minf(FIRST + k * STEP + randf_range(0.0, 0.006), LAST)
		_plan(list[k], t0, minf(t0 + randf_range(LENGTH[0], LENGTH[1]), END))

func _can(kind: String) -> bool:
	match kind:
		"pasangan": return not _couples(false).is_empty()
		"mengaji": return not f.homes(["melayu"]).is_empty()
		"ronda": return g.pop >= 12
	return true

func _plan(kind: String, t0: float, t1: float) -> void:
	tonight.append(kind)
	f._plan.append([t0, t1, func() -> Festival.Act: return _begin(kind), KEY, null, false])

func _begin(kind: String) -> Festival.Act:
	if g.sky.raining and forced == "":
		return null
	var a: Festival.Act = call(kind)
	if a == null:
		return null
	a.topic = "night_" + kind   # (what its people talk about: Says)
	_last[kind] = g.day
	_voices(a, kind)
	if not Prefs.told_malam and forced == "" and not g.loading:
		Prefs.told_malam = true
		Prefs.save_all()
		g.spot.emit(L.t("malam_note"), 0, func() -> Vector3: return a.where() if f.acts.has(a) and a.where() != Vector3.ZERO else Vector3.INF)
	return a

## Once a second: rain sends everybody home.
func tick(dt: float) -> void:
	_t += dt
	if _t < 1.0:
		return
	_t = 0.0
	if g.sky.raining and forced == "":
		for a: Festival.Act in f.acts.duplicate():
			if a.key == KEY:
				f._close(a)

# ---------- who and where ----------

## Husbands and wives (with `free`: those who are both at leisure now), those who have not walked for longest
## first: [[man, woman]].
func _couples(free := true) -> Array:
	var out: Array = []
	for u in g.agents.folk:
		if u.wed == 0 or u.fem or u.gone or (free and not f.at_leisure(u)):
			continue
		var w := th._unit(u.wed)
		if w != null and w != u and not w.gone and (not free or f.at_leisure(w)):
			out.append([u, w])
	out.sort_custom(func(a: Array, b: Array) -> bool: return int(_walked.get((a[0] as Agents.Unit).pid, -9)) < int(_walked.get((b[0] as Agents.Unit).pid, -9)))
	return out

## One of the communities that live here, the larger ones more often.
func _comm() -> String:
	return (g.agents.folk.pick_random() as Agents.Unit).comm if not g.agents.folk.is_empty() else g.founder()

## The door of a house of a community (one of its three fullest), or the middle of the kampung.
func _home(c: String) -> Vector2:
	var hs := f.homes([c])
	return g.door(hs[randi() % mini(3, hs.size())]) if not hs.is_empty() else f._heart()

## The door of a community's place of worship, or of one of its houses.
func _faith(c: String) -> Vector2:
	for b in g.blds:
		if str(D.B[b.id].get("faith", "")) == c:
			return g.door(b)
	return _home(c)

## A place by the water near a point: [a venue of 3 x 3 round it, the place, which way the water is]. [] if none.
func _bank(near: Vector2) -> Array:
	var s := th.shore(near)
	if s.is_empty():
		return []
	var v := Festival.Venue.new()
	v.o = (s[0] as Vector2) - Vector2(1.5, 1.5)
	v.w = 3.0
	v.d = 3.0
	return [v, s[0], (s[1] as Vector2).normalized()]

## A mark at a place in the world, facing a way in the world.
func _wm(v: Festival.Venue, p: Vector2, facing: Vector2, anim: String, more := {}) -> Dictionary:
	return th.m(p.x - v.o.x, p.y - v.o.y, atan2(facing.x, facing.y), anim, more)

## A thing at a place in the world.
func _wt(v: Festival.Venue, id: String, p: Vector2, angle := 0.0) -> Array:
	return [ModelsTale.mesh(id), p.x - v.o.x, p.y - v.o.y, angle]

## A flame's light that flickers for as long as the scene lasts.
func _flame(a: Festival.Act, at: Vector2, y: float, energy: float, reach: float, col := Color(1.0, 0.66, 0.32)) -> void:
	var l := th._lamp(a, at, y, col, energy, reach)
	if l == null:
		return
	var was := a.tick_cb
	a.tick_cb = func(x: Festival.Act, dt: float) -> void:
		if was.is_valid():
			was.call(x, dt)
		if is_instance_valid(l):
			l.light_energy = energy * (0.86 + 0.1 * sin(x.t * 9.0) + 0.06 * sin(x.t * 23.0 + 1.3))

## What is heard of each, now and then and never loud: [[sound, how loud] ...], [seconds between, at least and at most].
const HEARD := {
	"pasangan": [[["wave_wash", 0.4], ["laugh", 0.22]], [7.0, 12.0]],
	"suluh": [[["fish_jump", 0.5], ["wave_wash", 0.35], ["water_plop", 0.4]], [5.0, 10.0]],
	"congkak": [[["congkak", 0.5], ["congkak", 0.5], ["laugh", 0.25]], [3.0, 6.0]],
	"kelip": [[["children_laugh", 0.35], ["frog", 0.3]], [6.0, 11.0]],
	"bintang": [[["chatter", 0.25], ["owl", 0.3]], [8.0, 14.0]],
	"lagu": [[["hum_tune", 0.4], ["wave_wash", 0.3]], [6.0, 10.0]],
	"unggun": [[["chatter", 0.35], ["laugh", 0.3], ["ember_hiss", 0.3]], [5.0, 9.0]],
	"anyam": [[["hum_tune", 0.4], ["lullaby", 0.4], ["chatter", 0.28]], [6.0, 11.0]],
}

func _voices(a: Festival.Act, kind: String) -> void:
	if not HEARD.has(kind):
		return
	var l: Array = HEARD[kind][0]
	var gap: Array = HEARD[kind][1]
	var st := [randf_range(2.0, 5.0), 0]   # seconds to the next, which one
	var was := a.tick_cb
	a.tick_cb = func(x: Festival.Act, dt: float) -> void:
		if was.is_valid():
			was.call(x, dt)
		st[0] -= dt
		if st[0] > 0.0 or f.snap_for > 0:
			return
		st[0] = randf_range(float(gap[0]), float(gap[1]))
		var p := x.where()
		if p != Vector3.ZERO:
			var e: Array = l[int(st[1]) % l.size()]
			st[1] = int(st[1]) + 1 + randi() % 2
			f.sound(str(e[0]), p, float(e[1]))

# ---------- the scenes ----------

## A husband and wife go down to the water, walk along it, stand a while and look, and walk back.
func pasangan() -> Festival.Act:
	var cs := _couples()
	if cs.is_empty() and forced != "":   # (a review run in a kampung where nobody has married yet)
		for u in g.agents.folk:
			for w in g.agents.folk:
				if cs.is_empty() and not u.fem and w.fem and u.comm == w.comm and u.age == 1 and w.age == 1 and u.role == "villager" and w.role == "villager" and f.at_leisure(u) and f.at_leisure(w):
					cs.append([u, w])
	if cs.is_empty():
		if f._look:
			print("NIGHT pasangan: no couple at leisure")
		return null
	var man: Agents.Unit = cs[0][0]
	var woman: Agents.Unit = cs[0][1]
	var home := g.door(man.home) if man.home != null and g.blds.has(man.home) else f._heart()
	var s := th.shore(home, 7.0)
	if s.is_empty():
		if f._look:
			print("NIGHT pasangan: no shore")
		return null
	var line := _waterside(Vector2i((s[0] as Vector2).floor()), 8)
	if f._look:
		print("NIGHT pasangan: shore %s, %d tiles of waterside" % [str(s), line.size()])
	if line.size() < 3:
		return _stand(man, woman, s)
	var back := line.duplicate()
	back.reverse()
	back.remove_at(0)
	line.append_array(back)   # there and back again
	var a := Stroll.new()
	a.f = f
	a.comms = Festival.ALL
	var bare := {"r": "none", "l": "none", "both": "none"}   # nobody takes a hoe or a spear on an evening walk
	a.rows = [FestActs.r(0.0, -0.16, "stroll", "point", {"u": man, "it": bare}), FestActs.r(0.0, 0.16, "stroll", "look_up", {"u": woman, "it": bare})]
	a.pace = 0.2
	a.setup_line(line)
	a.stay = 5.0
	var say := func(x: FestActs.March, his: String, hers: String) -> void:
		for p in x.parts:
			p.anim = hers if p.u.fem else his
	a.halts = [[a.length * 0.26, 7.0, func(x: FestActs.March) -> void: say.call(x, "point", "look_up")],
		[a.length * 0.5, 10.0, func(x: FestActs.March) -> void: say.call(x, "talk", "laugh")],
		[a.length * 0.78, 6.0, func(x: FestActs.March) -> void: say.call(x, "look_up", "point")]]
	_walked[man.pid] = g.day
	return a

## Where the bank is too crowded to walk along, the two stand at the water side by side and look at it.
func _stand(man: Agents.Unit, woman: Agents.Unit, s: Array) -> Festival.Act:
	var v := Festival.Venue.new()
	v.o = (s[0] as Vector2) - Vector2(1.5, 1.5)
	v.w = 3.0
	v.d = 3.0
	var d := (s[1] as Vector2).normalized()
	var side := Vector2(-d.y, d.x)
	var bare := {"r": "none", "l": "none", "both": "none"}
	var a := FestActs.scene(f, v, Festival.ALL, [
		_wm(v, (s[0] as Vector2) - side * 0.17, d + side * 0.15, "point", {"u": man, "own": true, "it": bare, "next": [["point", 3.0], ["talk", 6.0], ["look_up", 5.0], ["listen", 6.0]]}),
		_wm(v, (s[0] as Vector2) + side * 0.17, d - side * 0.15, "look_up", {"u": woman, "own": true, "it": bare, "next": [["look_up", 5.0], ["listen", 5.0], ["laugh", 3.0], ["talk", 6.0]]})], [])
	a.mid = Vector3((s[0] as Vector2).x, 0, (s[0] as Vector2).y)
	_walked[man.pid] = g.day
	return a

## The tiles along the water from one of them, as far as they go each way: up to n, in order, as a line to walk.
func _waterside(from: Vector2i, n: int) -> PackedVector2Array:
	var chain: Array[Vector2i] = [from]
	var seen := {from: true}
	for end in 2:
		var cur := from
		while chain.size() < n:
			var nxt := Vector2i(-1, -1)
			for far: bool in [false, true]:   # right along the water where the bank lets one, else a step back from it
				for q: Vector2i in [Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0), Vector2i(0, -1), Vector2i(1, 1), Vector2i(-1, 1), Vector2i(1, -1), Vector2i(-1, -1)]:
					var t := cur + q
					if nxt.x >= 0 or seen.has(t) or not _by_water(t, far):
						continue
					if q.x != 0 and q.y != 0 and not (_dry(cur + Vector2i(q.x, 0)) or _dry(cur + Vector2i(0, q.y))):
						continue   # no cutting a corner through water or a wall
					nxt = t
			if nxt.x < 0:
				break
			seen[nxt] = true
			if end == 0:
				chain.append(nxt)
			else:
				chain.push_front(nxt)
			cur = nxt
	var out := PackedVector2Array()
	for t in chain:
		out.append(Vector2(t.x + 0.5, t.y + 0.5))
	return out

func _dry(t: Vector2i) -> bool:
	return t.x > 1 and t.y > 1 and t.x < Terrain.N - 2 and t.y < Terrain.N - 2 and f.free_at(Vector2(t.x + 0.5, t.y + 0.5)) and not g.occ.has(t) and th._open(t.x, t.y)

func _by_water(t: Vector2i, far := false) -> bool:
	if not _dry(t):
		return false
	for q: Vector2i in [Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0), Vector2i(0, -1), Vector2i(1, 1), Vector2i(-1, 1), Vector2i(1, -1), Vector2i(-1, -1)]:
		for k in range(1, 3 if far else 2):
			if (q.x == 0 or q.y == 0 or far) and g.terrain.tile(t.x + q.x * k, t.y + q.y * k) == Terrain.WATER and not g.terrain.bridge.has(t + q * k):
				return true
	return false

## Fishing by torchlight: the fish come to the light, a second man waits with the creel, a child has been let stay up.
func suluh() -> Festival.Act:
	var bk := _bank(f._heart())
	if bk.is_empty():
		return null
	var v: Festival.Venue = bk[0]
	var s: Vector2 = bk[1]
	var d: Vector2 = bk[2]
	var side := Vector2(-d.y, d.x)
	var torch := s + d * 0.16 + side * 0.08
	var fisher := {"who": "@nelayan", "own": true}   # one of the jetty's own men if he is free, with his own rod
	for u in g.agents.folk:
		if u.work != null and u.work.id == "jeti" and f.at_leisure(u):
			fisher = {"u": u, "own": true}
			break
	var l: Array = [
		_wm(v, s + d * 0.08 - side * 0.38, d, "fish", fisher),
		_wm(v, s - d * 0.02 + side * 0.5, d - side * 0.4, "squat", {"who": "any", "fem": 0, "own": true, "next": [["squat", 12.0], ["point", 3.0]]}),
		_wm(v, s - d * 0.5 + side * 0.1, d, "watch", {"who": "kid", "comm": Festival.ALL, "own": true, "next": [["watch", 7.0], ["point", 2.5], ["clap", 2.0]]})]
	var a := FestActs.scene(f, v, Festival.ALL, l, [_wt(v, "suluh", torch), _wt(v, "bakul", s - d * 0.12 + side * 0.72, 0.6)])
	a.mid = Vector3(s.x, 0, s.y)
	_flame(a, torch + d * 0.1, 0.56, 1.9, 3.6)
	return a

## The evening lesson: the imam on the mat, the children before him with their books on their stands.
func mengaji() -> Festival.Act:
	if f.homes(["melayu"]).is_empty():
		return null
	var v := th._field(3, 2, _faith("melayu") + Vector2(0.5, 1.3), "n_mengaji", 7.0)
	var l: Array = [th.m(1.5, 0.42, 0.0, "talk", {"who": "@imam", "comm": ["melayu"], "seat": "floor", "own": true, "next": [["talk", 8.0], ["listen", 7.0], ["point", 2.5]]})]
	var things: Array = [[ModelsTale.mesh("tikar:1.9:1.3"), 1.5, 0.9, 0.0], [ModelsTale.mesh("pelita"), 2.1, 0.5, 0.0]]
	for k in 4:
		var x := 0.84 + k * 0.44
		var z := 1.22 + 0.07 * absf(k - 1.5)
		l.append(th.m(x, z, th.look(x, z, 1.5, 0.42), "study", {"who": "kid", "comm": ["melayu"], "seat": "floor", "own": true, "off": k * 0.9}))   # (each with a book on its stand)
	var a := FestActs.scene(f, v, ["melayu"], l, things)
	_flame(a, v.at(2.1, 0.5), 0.34, 1.3, 2.8, Color(1.0, 0.76, 0.42))
	return a

## Congkak on a mat by a lamp: the shells go round and round, and a child keeps count of them.
func congkak() -> Festival.Act:
	var c := _comm()
	var v := th._field(3, 2, _home(c) + Vector2(0.5, 1.4), "n_congkak", 7.0)
	var l: Array = [
		th.m(1.31, 1.0, RIGHT, "congkak", {"who": "own", "comm": [c], "fem": 1, "grp": "c", "seat": ""}),
		th.m(1.69, 1.0, LEFT, "congkak_b", {"who": "own", "comm": [c], "fem": 1, "grp": "c", "seat": ""}),
		th.m(1.5, 0.52, 0.0, "watch", {"who": "kid", "comm": [c], "seat": "floor", "own": true, "next": [["watch", 8.0], ["point", 2.5], ["laugh", 2.5]]}),
		th.m(2.25, 1.3, -1.0, "talk", {"who": "own", "comm": [c], "seat": "floor", "own": true, "next": [["talk", 5.0], ["listen", 6.0], ["laugh", 2.5]]})]
	var a := FestActs.scene(f, v, [c], l, [[ModelsTale.mesh("tikar:1.7:1.2"), 1.6, 1.0, 0.0], [ModelsTale.mesh("pelita"), 0.95, 0.62, 0.0]])
	_flame(a, v.at(0.95, 0.62), 0.34, 1.3, 2.8, Color(1.0, 0.76, 0.42))
	return a

## Fireflies over the reeds, and the children who came down to see them.
func kelip() -> Festival.Act:
	var bk := _bank(f._heart() + Vector2(randf_range(-6.0, 6.0), randf_range(-6.0, 6.0)))
	if bk.is_empty():
		return null
	var v: Festival.Venue = bk[0]
	var s: Vector2 = bk[1]
	var d: Vector2 = bk[2]
	var side := Vector2(-d.y, d.x)
	var l: Array = [_wm(v, s - d * 0.75 - side * 0.15, d, "watch", {"who": "any", "fem": 1, "seat": "floor", "own": true, "next": [["watch", 9.0], ["call_in", 3.0], ["laugh", 2.5]]})]
	var does := [[["look_up", 5.0], ["point", 3.0], ["clap", 2.0]], [["point", 3.0], ["cheer", 2.0], ["look_up", 6.0]], [["clap", 2.0], ["look_up", 5.0], ["point", 3.0]]]
	for k in 3:
		l.append(_wm(v, s - d * (0.12 + 0.12 * (k % 2)) + side * (k - 1) * 0.42, d, does[k][0][0], {"who": "kid", "comm": Festival.ALL, "own": true, "off": k * 1.3, "next": does[k]}))
	var a := FestActs.scene(f, v, Festival.ALL, l)
	a.mid = Vector3(s.x, 0, s.y)
	_fireflies(a, s + d * 0.7, 30)
	return a

## A swarm of small lights that drift and wink over a place for as long as the scene lasts.
func _fireflies(a: Festival.Act, at: Vector2, n: int) -> void:
	var mesh := SphereMesh.new()
	mesh.radius = 0.014
	mesh.height = 0.028
	mesh.radial_segments = 6
	mesh.rings = 3
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color(0.93, 1.0, 0.45)
	mesh.material = mat
	var root := Node3D.new()
	root.position = Vector3(at.x, g.terrain.walk_y(at.x, at.y), at.y)
	f.add_child(root)
	a.props.append(root)
	var rng := Luck.dice()
	var flies: Array = []
	for k in (n if not Prefs.low else n / 2):
		var mi := MeshInstance3D.new()
		mi.mesh = mesh
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(mi)
		flies.append([mi, Vector3(rng.randf_range(-1.2, 1.2), rng.randf_range(0.1, 0.7), rng.randf_range(-0.8, 0.8)), rng.randf_range(0.0, TAU), rng.randf_range(0.5, 1.1)])
	th._lamp(a, at, 0.3, Color(0.8, 1.0, 0.45), 0.45, 1.8)
	var was := a.tick_cb
	a.tick_cb = func(x: Festival.Act, dt: float) -> void:
		if was.is_valid():
			was.call(x, dt)
		for e: Array in flies:
			var mi: MeshInstance3D = e[0]
			if not is_instance_valid(mi):
				return
			var ph: float = e[2]
			var w: float = e[3]
			mi.position = (e[1] as Vector3) + Vector3(sin(x.t * w * 0.7 + ph) * 0.22, sin(x.t * w * 1.1 + ph * 2.0) * 0.07, cos(x.t * w * 0.6 + ph * 1.7) * 0.22)
			mi.scale = Vector3.ONE * (0.25 + 1.1 * maxf(0.0, sin(x.t * w * 2.3 + ph * 3.0)))

## A family on a mat in the open, counting stars: father names them, the little ones find them.
func bintang() -> Festival.Act:
	var c := _comm()
	var v := th._field(3, 3, _home(c) + Vector2(randf_range(-2.0, 2.0), 3.0), "n_bintang", 9.0)
	var l: Array = [
		th.m(1.12, 1.4, 0.25, "point", {"who": "own", "comm": [c], "fem": 0, "seat": "floor", "own": true, "next": [["point", 4.0], ["look_up", 6.0], ["talk", 4.0]]}),
		th.m(1.92, 1.42, -0.25, "look_up", {"who": "own", "comm": [c], "fem": 1, "seat": "floor", "own": true, "next": [["look_up", 8.0], ["listen", 4.0], ["laugh", 2.5]]}),
		th.m(1.36, 1.86, 0.1, "look_up", {"who": "kid", "comm": [c], "seat": "floor", "own": true, "next": [["look_up", 6.0], ["point", 3.0]]}),
		th.m(1.72, 1.9, -0.1, "point", {"who": "kid", "comm": [c], "seat": "floor", "own": true, "off": 1.5, "next": [["point", 3.0], ["look_up", 7.0], ["clap", 2.0]]})]
	return FestActs.scene(f, v, [c], l, [[ModelsTale.mesh("tikar:1.5:1.1"), 1.5, 1.62, 0.0]])

## Somebody plays to the water, and a few have sat down to listen.
func lagu() -> Festival.Act:
	var bk := _bank(f._heart() + Vector2(randf_range(-5.0, 5.0), randf_range(-5.0, 5.0)))
	if bk.is_empty():
		return null
	var v: Festival.Venue = bk[0]
	var s: Vector2 = bk[1]
	var d: Vector2 = bk[2]
	var side := Vector2(-d.y, d.x)
	var c := "iban" if not f.homes(["iban"]).is_empty() and randf() < 0.5 else _comm()   # (the sape is the one that is heard)
	var tune: String = TUNE.get(c, "flute")
	var l: Array = [_wm(v, s + side * 0.1, d - side * 0.5, tune, {"who": "own", "comm": [c], "own": true, "seat": "floor" if tune == "sape" else ""})]
	for k in 3:
		var p := s - d * (0.55 + 0.1 * (k % 2)) + side * (k - 1) * 0.5
		l.append(_wm(v, p, s + side * 0.1 - p, "listen", {"who": "any" if k < 2 else "kid", "comm": Festival.ALL, "seat": ["floor", "legs", "floor"][k], "own": true, "next": th._listen(k)}))
	var a := FestActs.scene(f, v, Festival.ALL, l, [_wt(v, "pelita", s - d * 0.2 - side * 0.45)])
	a.mid = Vector3(s.x, 0, s.y)
	_flame(a, s - d * 0.2 - side * 0.45, 0.34, 1.1, 2.6, Color(1.0, 0.76, 0.42))
	return a

## A small fire in the open, tapioca in the embers, and the day talked over round it.
func unggun() -> Festival.Act:
	var v := th._field(3, 3, f._heart() + Vector2(randf_range(-5.0, 5.0), randf_range(1.0, 6.0)), "n_unggun", 10.0)
	var does := [["fan_fire", "squat"], ["eat", "floor"], ["talk", "floor"], ["laugh", "floor"], ["listen", "legs"], ["eat", "floor"]]
	var l: Array = []
	for k in does.size():
		var a := -2.2 + k * 0.88   # round the far side and the flanks; the near side is left open to the eye
		var x := 1.5 + sin(a) * 0.62
		var z := 1.4 + cos(a) * 0.62
		var more := {"who": "any" if k != 3 else "kid", "comm": Festival.ALL, "seat": does[k][1], "own": true, "off": k * 1.1}
		if does[k][0] in ["talk", "laugh", "listen"]:
			more["next"] = [[does[k][0], 5.0], ["listen", 5.0], ["talk", 4.0], ["laugh", 2.5]]
		l.append(th.m(x, z, th.look(x, z, 1.5, 1.4), does[k][0], more))
	var s := FestActs.scene(f, v, Festival.ALL, l, [[ModelsTale.mesh("api"), 1.5, 1.4, 0.0]])
	_flame(s, v.at(1.5, 1.4), 0.3, 2.0, 3.8, Color(1.0, 0.58, 0.24))
	return s

## The night watch: two men go from door to door with a lamp, and the clapper says that all is well.
func ronda() -> Festival.Act:
	var stops: Array = [f.hall_gate()]
	var seen := {}
	for u in g.agents.folk:
		if not seen.has(u.comm) and stops.size() < 5:
			seen[u.comm] = true
			stops.append(_home(u.comm) + Vector2(0, 0.6))
	if stops.size() < 3:
		stops.append(f._heart())
	stops.append(f.hall_gate())
	var a := FestActs.march(f, stops, Festival.ALL, [
		FestActs.r(0.0, -0.1, "walk", "lamp_up", {"who": "any", "fem": 0, "it": {"r": "hand_lamp"}}),
		FestActs.r(0.42, 0.1, "walk", "look_up", {"who": "any", "fem": 0})], 0.3)
	if a.length < 4.0:
		return null
	a.stay = 4.0
	for k in range(1, stops.size() - 1):
		a.halts.append([stops[k], 4.5, func(x: FestActs.March) -> void: f.sound("clapper", x.mid, 0.5)])
	return a

## Plaiting and talk by a lamp at the foot of the steps; the smallest has fallen asleep against her mother.
func anyam() -> Festival.Act:
	var c := _comm()
	var v := th._field(3, 2, _home(c) + Vector2(-0.5, 1.4), "n_anyam", 7.0)
	var l: Array = [
		th.m(1.05, 0.95, 0.55, "ketupat_weave", {"who": "own", "comm": [c], "fem": 1, "seat": "floor", "own": true}),
		th.m(1.95, 0.95, -0.55, "ketupat_weave", {"who": "own", "comm": [c], "fem": 1, "seat": "floor", "own": true, "off": 1.7}),
		th.m(1.5, 0.5, 0.0, "talk", {"who": "own", "comm": [c], "fem": 1, "seat": "floor", "own": true, "next": [["talk", 6.0], ["laugh", 2.5], ["listen", 5.0]]}),
		th.m(2.3, 0.6, -0.8, "doze", {"who": "kid", "comm": [c], "seat": "floor", "own": true})]
	var a := FestActs.scene(f, v, [c], l, [[ModelsTale.mesh("tikar:1.8:1.1"), 1.5, 0.8, 0.0], [ModelsTale.mesh("pelita"), 1.5, 1.25, 0.0]])
	_flame(a, v.at(1.5, 1.25), 0.34, 1.3, 2.8, Color(1.0, 0.76, 0.42))
	return a
