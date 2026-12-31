class_name SportGames
extends RefCounted
## The games of the sports places, one class each: the foot race, the tug of war, sepak raga in a ring, shooting at the
## straw targets and swimming from the landing. A game (Bout) is given its people and the place and then leads them
## step by step: where each one is, which way they look, what they are seen doing (the animations of anims_sport.gd
## are led from here), and the things of the game - the ball, the rope, the arrows, the splashes.
##
## The same games are played of an evening by whoever has come (Sports: `fest` false, they go on for as long as
## somebody plays) and on Sports Day by the three teams (SportDay.Contest: `fest` true, they end with `done` and a
## placing in `rank`). Nothing here uses the game's own random numbers.

class Bout extends RefCounted:
	var g: Game
	var v: Festival.Venue
	var host: Node3D
	var fest := false
	var who: Array = []          # Agents.Unit
	var team: Array = []         # the team of each (Sports Day)
	var t := 0.0
	var done := false
	var rank: Array = []         # teams, the best first
	var best: Agents.Unit = null # the one who won it (null: a whole team did)
	var props: Array = []
	var rng := Luck.dice()
	var mine: Agents.Unit = null # the one the player has joined as
	var push := 0.0              # the player's help just now, 0..1 (SportUI; it fades by itself)
	var want := ""               # what the player's hand can do just now: "" | "tap" | "aim"
	var aim := -1.0              # the player's last aim, 0..1 (-1: none)
	var note := ""               # a number to show beside the game (touches, points)
	var _dt := 0.016
	func setup(game: Game, venue: Festival.Venue, parent: Node3D, feast: bool) -> Bout:
		g = game
		v = venue
		host = parent
		fest = feast
		return self
	func step(dt: float) -> void:
		_dt = dt
		t += dt
		push = maxf(0.0, push - dt * 0.45)
		tick(dt)
	func tick(_d: float) -> void: pass
	## Sports Day is moving on: whatever stands is the result, and everybody is put where the game would have left them.
	func finish() -> void:
		done = true
	func busy(_u: Agents.Unit) -> bool:
		return false
	## What is kept of each of `who`, one list beside another (so that somebody can be taken out of all of them).
	func _per() -> Array:
		return []
	## Somebody has gone (home, or taken ill).
	func leave(k: int) -> void:
		if k < who.size():
			if is_instance_valid((who[k] as Agents.Unit).node):
				Chars.set_cue((who[k] as Agents.Unit).node, Vector3.ZERO)
			who.remove_at(k)
		if k < team.size():
			team.remove_at(k)
		for l: Array in _per():
			if k < l.size():
				l.remove_at(k)
	func _renumber(came: Array, k: int) -> void:
		came.erase(k)
		for q in came.size():
			if int(came[q]) > k:
				came[q] = int(came[q]) - 1
	func local(p: Vector2) -> Vector2:
		return g.fest._local(v, p)
	func at(x: float, z: float) -> Vector2:
		return v.at(x, z)
	func loc(p: Vector2) -> Vector2:
		return v.at(p.x, p.y)
	## A facing of the place's own frame (0 = to the front, PI/2 = to +x) as a direction on the map.
	func dir(a: float) -> Vector2:
		var q := Vector2(sin(a), cos(a))
		return Vector2(q.x * cos(v.rot) + q.y * sin(v.rot), -q.x * sin(v.rot) + q.y * cos(v.rot))
	func put(u: Agents.Unit, p: Vector2, d: Vector2, anim: String, speed := 0.0) -> void:
		u.pos = p
		u.anim = anim
		u.vel = speed
		if d.length_squared() > 0.0001:
			if fest:
				u.node.rotation.y = lerp_angle(u.node.rotation.y, atan2(d.x, d.y), minf(1.0, _dt * 10.0))
			else:
				u.face = d
	## Walks somebody towards a point; true once there.
	func go(u: Agents.Unit, to: Vector2, d: Vector2, there: String, pace := 0.75) -> bool:
		var left := to - u.pos
		var far := left.length()
		if far < 0.03:
			put(u, to, d, there)
			return true
		put(u, u.pos + left / far * minf(far, pace * _dt), left, "walk" if pace < 1.1 else "run", pace)
		return false
	## Their feet at a height above the sea's level, whatever is under them (the air, the water).
	func high(u: Agents.Unit, y: float) -> void:
		u.gy_till = -1.0
		u.lift = y - g.agents.ground_y(u.pos)
		u.sl = u.lift
	func floor_y(p: Vector2) -> float:
		return g.agents.ground_y(p)
	func cue(u: Agents.Unit, c: Vector3) -> void:
		if is_instance_valid(u.node):
			Chars.set_cue(u.node, c)
	func thing(m: Mesh) -> MeshInstance3D:
		var n := MeshInstance3D.new()
		n.mesh = m
		if Prefs.low:
			n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		n.set_meta("sport", true)
		host.add_child(n)
		props.append(n)
		return n
	func skill(u: Agents.Unit, salt: int, job := "") -> float:
		return clampf(g.agents.frac(u, salt) * 0.75 + (0.25 if job != "" and u.work != null and u.work.id == job else 0.1), 0.0, 1.0)
	func sound(n: String, p: Vector2, gain := 0.6) -> void:
		if g.fest != null:
			g.fest.sound(n, Vector3(p.x, 0.3, p.y), gain)
	## The people are let go of and the things are taken away.
	func drop() -> void:
		for u: Agents.Unit in who:
			if is_instance_valid(u.node):
				Chars.set_cue(u.node, Vector3.ZERO)
		for n: Node3D in props:
			if is_instance_valid(n):
				n.queue_free()
		props.clear()
	func _rank_by(score: Array) -> void:   # the higher the better; a tie goes to the team that was there first
		var best_of := {}
		for k in who.size():
			var tm: int = team[k] if k < team.size() else k
			best_of[tm] = maxf(float(best_of.get(tm, -1e9)), float(score[k]))
		rank = best_of.keys()
		rank.sort_custom(func(a: int, b: int) -> bool: return float(best_of[a]) > float(best_of[b]) or (float(best_of[a]) == float(best_of[b]) and a < b))

# ---------- the foot race ----------

## Round the track: on Sports Day one runner of each team, RACE_LAPS times round; of an evening each at their own pace.
class Race extends Bout:
	const S0 := 0.06             # just behind the line
	const PACE := 1.5
	var laps := 2.0
	var s: Array = []            # how far each has run
	var st: Array = []           # 0 waiting, 1 running, 2 easing off, 3 there
	var c: Array = []            # each one's own clock in that
	var form: Array = []
	var came: Array = []         # in the order they came in
	var o: Array = []            # how far out from the middle of the track each one runs
	func _per() -> Array:
		return [s, st, c, form, o]
	func leave(k: int) -> void:
		super.leave(k)
		_renumber(came, k)
	static func out_of(k: int, n: int) -> float:
		return (k - (n - 1) * 0.5) * 0.17
	## Where the k-th of n stands at the start: [place, facing] in the ground's own frame.
	static func mark(k: int, n: int) -> Array:
		return [ModelsSport.lane_at(S0, out_of(k, n)), PI * 0.5]
	func _sync() -> void:
		while s.size() < who.size():
			s.append(S0)
			st.append(0)
			c.append(rng.randf_range(1.0, 5.0) if not fest else 0.0)
			form.append(rng.randf())
			var k := o.size()
			o.append(out_of(k, who.size()) if fest else clampf(local((who[k] as Agents.Unit).pos).y - ModelsSport.LANE.end.y, -0.2, 0.2))
	func _spot(k: int, d: float) -> Array:
		var p := ModelsSport.lane_at(d, float(o[k]))
		var q := ModelsSport.lane_at(d + 0.06, float(o[k]))
		return [loc(p), loc(q) - loc(p)]
	func busy(u: Agents.Unit) -> bool:
		var k := who.find(u)
		return k >= 0 and k < st.size() and (st[k] == 1 or st[k] == 2)
	func tick(dt: float) -> void:
		_sync()
		var total := S0 + laps * ModelsSport.lane_len()
		var set_at := 1.2
		var off := 2.6
		want = ""
		for k in who.size():
			var u: Agents.Unit = who[k]
			var e := _spot(k, s[k])
			c[k] = float(c[k]) + dt
			match int(st[k]):
				0:
					if fest:
						put(u, e[0], e[1], "sprint_ready")
						cue(u, Vector3(smoothstep(set_at, set_at + 0.5, t), 0, 0))
						if t >= off:
							st[k] = 1
							c[k] = 0.0
							if k == 0:
								sound("drum_call", e[0], 0.7)
					else:
						c[k] = float(c[k]) - dt * 2.0
						var left: float = c[k]
						put(u, e[0], e[1], "sprint_ready" if left < 1.2 else ("wipe_brow" if int(left * 0.4 + k) % 3 == 0 else "idle"))
						cue(u, Vector3(smoothstep(1.0, 0.3, left), 0, 0))
						if left <= 0.0:
							st[k] = 1
							c[k] = 0.0
							s[k] = S0
				1:
					var sp := PACE * (0.93 + 0.09 * float(form[k]) + 0.045 * sin(t * 1.3 + float(form[k]) * 40.0)) if fest else PACE * (0.72 + 0.1 * float(form[k]))
					if fest and u == mine:
						sp *= 1.0 + 0.1 * push
						want = "tap"
					sp *= smoothstep(-0.2, 0.9, float(c[k]))
					s[k] = float(s[k]) + sp * dt
					e = _spot(k, s[k])
					put(u, e[0], e[1], "run", sp)
					if float(s[k]) >= (total if fest else S0 + ModelsSport.lane_len()):
						st[k] = 2
						c[k] = 0.0
						if fest:
							came.append(k)
				2:   # a few more strides, slower and slower
					var w := 1.0 - float(c[k]) / 1.1
					if w <= 0.0:
						st[k] = 3 if fest else 0
						c[k] = -rng.randf_range(5.0, 9.0) if fest else rng.randf_range(5.0, 9.0)
						if not fest:
							s[k] = S0 if absf(fposmod(float(s[k]) - S0, ModelsSport.lane_len())) > 0.02 else float(s[k])
					else:
						s[k] = float(s[k]) + PACE * 0.7 * w * dt * (1.0 if fest else 0.0)
						e = _spot(k, s[k])
						put(u, e[0], e[1], "run" if w > 0.45 else "walk", PACE * 0.7 * w)
				3:
					var first: bool = not came.is_empty() and came[0] == k
					put(u, e[0], dir(0.5), "cheer" if first else ["clap", "wipe_brow", "laugh"][k % 3])
		if fest and not done and (came.size() >= who.size() and not st.has(2) or t > 60.0):
			_result()
	func _result() -> void:
		var sc: Array = []
		for k in who.size():
			var place := came.find(k)
			sc.append(-float(place) if place >= 0 else -99.0 + float(s[k]))
		_rank_by(sc)
		var top := 0
		for k in who.size():
			if float(sc[k]) > float(sc[top]):
				top = k
		best = who[top] if not who.is_empty() else null
		done = true
		want = ""
	func finish() -> void:
		if done:
			return
		_sync()
		for k in who.size():
			if st[k] != 3:
				if not came.has(k) and st[k] == 2:
					came.append(k)
				st[k] = 3
		_result()

# ---------- the tug of war ----------

## Two sides on one rope. Sports Day: the first two teams pull, and the third pulls the side that won.
class Tug extends Bout:
	const WIN := 0.3
	const BEAT := 1.15
	var side: Array = []         # of each: -1 the left of the rope, 1 the right, 0 looking on
	var shift := 0.0             # where the middle of the rope is (+ = to the right)
	var vel := 0.0
	var state := 0               # 0 taking up the rope, 1 pulling, 2 it is decided, 3 changing over
	var c := 0.0
	var rope: MeshInstance3D
	var bias := 0.0
	var ph := [0.0, 0.0]
	var won := 0                 # the side that took the last pull
	var bouts: Array = []        # Sports Day: [left team, right team] of each pull, and who took it
	var pull_no := 0
	func _sides() -> void:
		if fest:
			if bouts.is_empty():
				var ts: Array = []
				for x: int in team:
					if not ts.has(x):
						ts.append(x)
				ts.sort()
				bouts = [[ts[0], ts[1] if ts.size() > 1 else ts[0], -1]]
				if ts.size() > 2:
					bouts.append([-1, ts[2], -1])
			var b: Array = bouts[pull_no]
			side.resize(who.size())
			for k in who.size():
				side[k] = -1 if team[k] == b[0] else (1 if team[k] == b[1] else 0)
		else:   # whoever has come, turn and turn about, so that the sides are as even as they can be
			side.resize(who.size())
			for k in who.size():
				side[k] = -1 if k % 2 == 0 else 1
	func _n(sd: int) -> int:
		return side.count(sd)
	func _begin() -> void:
		state = 0
		c = 0.0
		shift = 0.0
		vel = 0.0
		bias = rng.randf_range(0.25, 0.6) * (1.0 if rng.randf() < 0.5 else -1.0)
		ph = [rng.randf() * TAU, rng.randf() * TAU]
	func busy(_u: Agents.Unit) -> bool:
		return state == 1
	func tick(dt: float) -> void:
		if rope == null:
			rope = thing(ModelsSport.rope_mesh(1.3))
			_begin()
		var was := side.duplicate()
		_sides()
		if not fest and was != side and state != 0:
			_begin()
		var both := _n(-1) > 0 and _n(1) > 0
		c += dt
		want = ""
		var heave := [0.0, 0.0]
		match state:
			0:
				if both and c > (2.2 if fest else 1.6) and _all_on():
					state = 1
					c = 0.0
					sound("drum_call", loc(ModelsSport.TUG), 0.6)
			1:
				for q in 2:
					heave[q] = pow(maxf(0.0, sin(t * TAU / BEAT + q * 2.2)), 2.0)
				var f: float = bias * 0.5 + 0.85 * sin(t * 0.9 + float(ph[0])) + 0.5 * sin(t * 2.3 + float(ph[1])) + (heave[1] - heave[0]) * 0.6
				f += float(_n(1) - _n(-1)) * 0.5
				if c > 7.0:   # it has gone on long enough: whoever is ahead takes it
					f += (signf(shift) if absf(shift) > 0.02 else signf(bias)) * (c - 7.0) * 0.5
				if mine != null and who.has(mine) and side[who.find(mine)] != 0:
					f += float(side[who.find(mine)]) * push * 0.9
					want = "tap"
				vel = lerpf(vel, clampf(f, -1.6, 1.6) * 0.075, minf(1.0, dt * 3.0))
				shift += vel * dt
				if absf(shift) >= WIN or not both:
					won = 1 if shift > 0.0 else -1
					state = 2
					c = 0.0
					if fest:
						var b: Array = bouts[pull_no]
						b[2] = b[1] if won > 0 else b[0]
			2:
				vel = lerpf(vel, 0.0, minf(1.0, dt * 4.0))
				if c > (3.0 if fest else 4.5):
					if fest and pull_no + 1 < bouts.size():
						var b: Array = bouts[pull_no]
						var nx: Array = bouts[pull_no + 1]
						nx[0] = b[2]   # (the side that won stays on the rope and crosses to the left)
						pull_no += 1
						_begin()
					elif fest:
						if not done:
							_result()
					else:
						_begin()
		var up := 1.0 if state == 1 else (smoothstep(0.6, 1.4, c) if state == 0 and both else (1.0 - smoothstep(0.3, 1.0, c) if state == 2 else 0.0))
		var mid := loc(Vector2(ModelsSport.TUG.x + shift, ModelsSport.TUG.y))
		rope.position = Vector3(mid.x, floor_y(mid) + lerpf(0.022, AnimsSport.ROPE_Y + sin(t * 31.0) * 0.002 * (heave[0] + heave[1]), up), mid.y)
		rope.rotation.y = v.rot
		rope.scale = Vector3(1, lerpf(0.06, 1.0, up), 1)
		for k in who.size():
			var u: Agents.Unit = who[k]
			var sd: int = side[k]
			if sd == 0:   # the team that waits its turn, in a row behind the rope
				var w := 0
				for j in k:
					w += int(side[j] == 0)
				go(u, loc(Vector2(ModelsSport.TUG.x - 0.3 + 0.3 * w, ModelsSport.TUG.y - 0.48)), dir(0.0), ["clap", "cheer", "watch"][(k + int(t * 0.4)) % 3])
				continue
			var i := 0
			for j in k:
				i += int(side[j] == sd)
			var alt := 1.0 if i % 2 == 0 else -1.0
			var d := dir(-PI * 0.5 * sd)   # towards the middle
			var x := ModelsSport.TUG.x + shift + sd * (0.34 + 0.28 * i)
			var p := loc(Vector2(x, ModelsSport.TUG.y)) + Vector2(d.y, -d.x) * alt * 0.045
			if state == 1 or (state == 0 and u.pos.distance_to(p) < 0.04 and up > 0.0):
				put(u, p, d, "tug", absf(vel))
				cue(u, Vector3(heave[0 if sd < 0 else 1] * up, clampf(vel * sd / 0.07, -1.0, 1.0), alt))
			elif state == 0:
				go(u, p, d, "idle" if not both else "tug")
				cue(u, Vector3(0, 0, alt))
			else:
				put(u, u.pos, d, ("cheer" if (i + int(c * 1.2)) % 3 != 2 else "laugh") if sd == won else ["laugh", "wipe_brow", "clap"][(i + k) % 3])
	func _all_on() -> bool:
		for k in who.size():
			if side[k] != 0 and (who[k] as Agents.Unit).anim != "tug":
				return false
		return true
	func _result() -> void:
		var last: Array = bouts[bouts.size() - 1]
		var first: int = int(last[2]) if int(last[2]) >= 0 else int(last[1])
		rank = [first]
		for b: Array in [last, bouts[0]]:
			for q in 2:
				if int(b[q]) >= 0 and not rank.has(int(b[q])):
					rank.append(int(b[q]))
		best = null
		done = true
		want = ""
	func finish() -> void:
		if done:
			return
		_sides()
		for b: Array in bouts:
			if int(b[2]) < 0:
				b[2] = b[1] if (shift > 0.0 or (shift == 0.0 and bias > 0.0)) and int(b[1]) >= 0 else (b[0] if int(b[0]) >= 0 else b[1])
				if b != bouts[bouts.size() - 1]:
					bouts[bouts.size() - 1][0] = b[2]
		state = 2
		c = 9.0
		_result()

# ---------- sepak raga ----------

## A ring that keeps the rattan ball up with foot, knee and head. Sports Day: each team in turn, and the touches are
## counted until the ball comes down.
class Raga extends Bout:
	const BEAT := 0.95
	var ball: MeshInstance3D
	var ring: Array = []         # who is in the ring just now
	var a := -1                  # who touched it last, who gets it next (places in `ring`)
	var b := -1
	var t0 := 0.0                # when it was touched
	var n := 0                   # touches of this spell
	var fall := 12               # the touch at which it comes down
	var state := 0               # 0 coming together, 1 playing, 2 it is down
	var c := 0.0
	var from := Vector3.ZERO
	var to := Vector3.ZERO
	var turn := 0                # Sports Day: which team is in the ring
	var order: Array = []
	var count := {}              # team -> touches
	func busy(u: Agents.Unit) -> bool:
		return state == 1 and ring.has(u)
	func _teams() -> Array:
		var ts: Array = []
		for x: int in team:
			if not ts.has(x):
				ts.append(x)
		ts.sort()
		return ts
	func _touch_of(u: Agents.Unit, kind: int) -> Vector3:
		var q := AnimsFest._touch_at(kind, -1.0)
		var r: float = u.node.rotation.y if fest else atan2(u.face.x, u.face.y)
		return Vector3(u.pos.x, floor_y(u.pos) + u.lift, u.pos.y) + Vector3(q.x * cos(r) + q.z * sin(r), q.y, -q.x * sin(r) + q.z * cos(r))
	func _serve() -> void:
		n = 0
		state = 1
		a = rng.randi() % ring.size()
		b = _next(a)
		t0 = t
		from = _touch_of(ring[a], 0)
		to = _touch_of(ring[b], AnimsFest._touch(1))
		if fest:
			var tm: int = order[turn]
			var sk := 0.0
			for u: Agents.Unit in ring:
				sk += skill(u, 3) / ring.size()
			fall = 6 + int(round(sk * 5.0 + rng.randf() * 4.0))
		else:
			fall = rng.randi_range(11, 24)
	func _next(k: int) -> int:
		if ring.size() < 2:
			return k
		var q := rng.randi() % (ring.size() - 1)
		return q if q < k else q + 1
	func tick(dt: float) -> void:
		if ball == null:
			ball = thing(ModelsSport.ball_mesh())
			ball.visible = false
			order = _teams()
		c += dt
		want = ""
		var mid := loc(ModelsSport.RAGA)
		# who is in the ring
		var now: Array = []
		for k in who.size():
			if not fest or (turn < order.size() and team[k] == order[turn]):
				now.append(who[k])
		if now != ring:
			ring = now
			if state == 1 and not fest:
				state = 0
				c = 0.0
		var np := ring.size()
		var set_ := true
		for k in who.size():
			var u: Agents.Unit = who[k]
			var i := ring.find(u)
			if i >= 0:
				if fest:
					var ang := TAU * i / maxi(np, 1) + 0.6
					var p := loc(ModelsSport.RAGA + Vector2(sin(ang), cos(ang)) * (ModelsSport.RAGA_R if np > 1 else 0.0))
					if state != 1 and not go(u, p, mid - p if np > 1 else dir(0.4), "raga_ring"):
						set_ = false
				if state == 1:
					put(u, u.pos, mid - u.pos if np > 1 else dir(0.4), "raga_ring" if np > 1 else "sepak_solo")
			elif fest:   # the teams that wait stand round behind, where they do not hide the game
				var w := 0
				for j in k:
					w += int(not ring.has(who[j]))
				var ang := PI + (w - 2.0) * 0.42
				var p := loc(ModelsSport.RAGA + Vector2(sin(ang), cos(ang)) * 0.86)
				go(u, p, mid - p, ["clap", "watch", "cheer", "watch"][(k + int(t * 0.3)) % 4])
		match state:
			0:
				ball.visible = false
				for u: Agents.Unit in ring:
					if not fest or set_:
						put(u, u.pos, mid - u.pos if np > 1 else dir(0.4), "idle" if np > 1 else "sepak_solo")
						cue(u, Vector3(9, 0, 0))
				if np >= 2 and set_ and c > 1.2:
					_serve()
			1:
				if np < 2:
					state = 0
					c = 0.0
					return
				a = mini(a, np - 1)
				b = mini(b, np - 1)
				var q := (t - t0) / BEAT
				if q >= 1.0:   # the touch
					n += 1
					t0 += BEAT
					q -= 1.0
					a = b
					b = _next(a)
					from = to
					sound("pop", Vector2(from.x, from.z), 0.35)
					if fest:
						count[order[turn]] = n
						note = str(n)
					if n >= fall + (2 if fest and mine != null and ring.has(mine) and push > 0.3 else 0):   # the next one will not reach it
						var o: Agents.Unit = ring[b]
						var away := (Vector2(o.pos.x, o.pos.y) - mid).normalized() * 0.22
						to = Vector3(o.pos.x + away.x, floor_y(o.pos) + 0.036, o.pos.y + away.y)
						state = 2
						c = 0.0
					else:
						to = _touch_of(ring[b], AnimsFest._touch(n + 1))
				if fest and mine != null and ring.has(mine):
					want = "tap"
				for k in np:
					var u: Agents.Unit = ring[k]
					var kind := AnimsFest._touch(n)
					if k == a and (t - t0) < 0.5:
						cue(u, Vector3(t - t0, kind, 0))
					elif k == b and state == 1:
						cue(u, Vector3(t - t0 - BEAT, AnimsFest._touch(n + 1), 0))
					else:
						cue(u, Vector3(9, 0, 0))
				ball.visible = true
				ball.position = AnimsFest._flight(from, to, clampf(q, 0.0, 1.0), 0.42)
				ball.rotation = Vector3(t * 5.0, 0, t * 2.0)
			2:   # it comes down, hops twice and lies still; they laugh
				var q := c / BEAT
				if q < 1.0:
					ball.position = AnimsFest._flight(from, to, q, 0.42)
				else:
					var h := maxf(0.0, 1.0 - (q - 1.0) * 1.4)
					ball.position = to + Vector3(0, absf(sin((q - 1.0) * 7.0)) * 0.07 * h * h, 0)
				for k in np:
					var u: Agents.Unit = ring[k]
					cue(u, Vector3(t - t0 if k == a and t - t0 < 0.5 else 9.0, AnimsFest._touch(n), 0))
					if q > 0.8:
						put(u, u.pos, mid - u.pos, ["laugh", "clap", "laugh", "wipe_brow"][k % 4])
				if c > 3.6:
					if fest:
						turn += 1
						if turn >= order.size():
							if not done:
								_result()
							turn = order.size()
							state = 3
							return
					state = 0
					c = 0.0
			3:
				ball.visible = true
				for k in who.size():
					put(who[k], (who[k] as Agents.Unit).pos, dir(0.3), "cheer" if not rank.is_empty() and team[k] == rank[0] else "clap")
	func _result() -> void:
		var sc: Array = []
		for k in who.size():
			sc.append(float(count.get(team[k], 0)))
		_rank_by(sc)
		best = null
		note = ""
		done = true
		want = ""
	func finish() -> void:
		if done:
			return
		order = _teams() if order.is_empty() else order
		for tm: int in order:
			if not count.has(tm):
				count[tm] = n if turn < order.size() and order[turn] == tm and n > 0 else rng.randi_range(6, 12)
		turn = order.size()
		state = 3
		_result()

# ---------- shooting at the straw targets ----------

## Bows at the line: an arrow is laid on, drawn, loosed, and flies into the straw. Sports Day: three arrows each.
class Shoot extends Bout:
	const FLY := 0.42
	var ph: Array = []           # each one's clock in the shot (negative: a breath between two)
	var shot: Array = []         # arrows loosed
	var score: Array = []
	var fly: Array = []          # [arrow, from, to, seconds]
	var stuck: Array = []
	var need := 3
	var lvl := 1
	var end_c := 0.0
	static func mark(k: int) -> Array:
		return [Vector2(ModelsSport.LINE_X, ModelsSport.LANES[k % 3]), PI * 0.5]
	func _per() -> Array:
		return [ph, shot, score]
	func _lane(u: Agents.Unit) -> int:
		var z := local(u.pos).y
		var k := 0
		for q in 3:
			if absf(float(ModelsSport.LANES[q]) - z) < absf(float(ModelsSport.LANES[k]) - z):
				k = q
		return k
	func _sync() -> void:
		while ph.size() < who.size():
			var k := ph.size()
			ph.append(-0.4 - 0.7 * k if fest else -rng.randf_range(0.5, 3.0))
			shot.append(0)
			score.append(0.0)
	func busy(u: Agents.Unit) -> bool:
		var k := who.find(u)
		return k >= 0 and k < ph.size() and float(ph[k]) > 0.8 and float(ph[k]) < AnimsSport.BOW_LOOSE + 0.6
	func tick(dt: float) -> void:
		_sync()
		want = ""
		var all_done := true
		for k in who.size():
			var u: Agents.Unit = who[k]
			var d := dir(PI * 0.5)
			if fest and int(shot[k]) >= need and float(ph[k]) >= AnimsSport.BOW_LEN:
				put(u, u.pos, dir(0.9), "idle" if not done else ("cheer" if u == best else "clap"))
				continue
			all_done = false
			var was: float = ph[k]
			ph[k] = was + dt
			put(u, u.pos, d, "bow_shoot" if float(ph[k]) > 0.0 else "idle")
			cue(u, Vector3(maxf(0.0, float(ph[k])), 0, 0))
			if fest and u == mine and float(ph[k]) > 1.0 and float(ph[k]) < AnimsSport.BOW_LOOSE and aim < 0.0:
				want = "aim"
			if was < AnimsSport.BOW_LOOSE and float(ph[k]) >= AnimsSport.BOW_LOOSE:
				_loose(k)
			if float(ph[k]) >= AnimsSport.BOW_LEN and (not fest or int(shot[k]) < need):
				ph[k] = -rng.randf_range(0.3, 0.9) if fest else -rng.randf_range(1.5, 4.0)
		for q in range(fly.size() - 1, -1, -1):
			var e: Array = fly[q]
			e[3] = float(e[3]) + dt
			var w := minf(1.0, float(e[3]) / FLY)
			var n: MeshInstance3D = e[0]
			var p: Vector3 = (e[1] as Vector3).lerp(e[2], w) + Vector3(0, 0.05 * sin(w * PI), 0)
			var ahead: Vector3 = (e[1] as Vector3).lerp(e[2], minf(1.0, w + 0.05)) + Vector3(0, 0.05 * sin(minf(1.0, w + 0.05) * PI), 0)
			n.position = p
			if ahead.distance_squared_to(p) > 0.000001:
				n.basis = Basis.looking_at(p - ahead, Vector3.UP)
			if w >= 1.0:
				n.position = e[2]
				n.basis = Basis.looking_at((e[1] as Vector3) - (e[2] as Vector3) + Vector3(0, -0.03, 0), Vector3.UP)
				fly.remove_at(q)
				stuck.append(n)
				sound("fletch", Vector2(p.x, p.z), 0.3)
				if not fest and stuck.size() > 7:
					var old: MeshInstance3D = stuck.pop_front()
					props.erase(old)
					old.queue_free()
		if fest and all_done and fly.is_empty() and not done:
			end_c += dt
			if end_c > 0.8:
				_result()
	func _loose(k: int) -> void:
		var u: Agents.Unit = who[k]
		var acc := clampf(0.4 + 0.4 * skill(u, 5, "pemburu") + rng.randf_range(-0.28, 0.28), 0.12, 1.0)
		if fest and u == mine and aim >= 0.0:
			acc = maxf(acc * 0.85, aim)
			aim = -1.0
		shot[k] = int(shot[k]) + 1
		var pts := int(round(acc * 10.0))
		score[k] = float(score[k]) + pts
		if fest and (u == mine or mine == null):
			note = str(int(score[k]))
		var m := ModelsSport.target(lvl, _lane(u))
		var ang := rng.randf() * TAU
		var r := (1.0 - acc) * 0.13
		var hit := loc(Vector2(m.x, m.z + cos(ang) * r))
		var fwd := dir(PI * 0.5)
		var from := Vector3(u.pos.x + fwd.x * 0.2, floor_y(u.pos) + u.lift + 0.335, u.pos.y + fwd.y * 0.2)
		var n := thing(ModelsSport.arrow_mesh())
		n.position = from
		fly.append([n, from, Vector3(hit.x, floor_y(u.pos) + m.y + sin(ang) * r * 0.8, hit.y), 0.0])
		sound("bowstring", u.pos, 0.4)
	func _result() -> void:
		_rank_by(score)
		var top := 0
		for k in who.size():
			if float(score[k]) > float(score[top]):
				top = k
		best = who[top] if not who.is_empty() else null
		done = true
		want = ""
	func finish() -> void:
		if done:
			return
		_sync()
		for k in who.size():
			while int(shot[k]) < need:
				shot[k] = int(shot[k]) + 1
				score[k] = float(score[k]) + round(clampf(0.4 + 0.4 * skill(who[k], 5, "pemburu") + rng.randf_range(-0.28, 0.28), 0.12, 1.0) * 10.0)
			ph[k] = AnimsSport.BOW_LEN
		for e: Array in fly:
			(e[0] as Node3D).position = e[2]
		fly.clear()
		_result()

# ---------- swimming ----------

## Off the end of the landing, out to the pole and back, and up the ladder.
class Swim extends Bout:
	const SWIM_Y := -0.03
	const TREAD_Y := -0.36
	var reach := 1.4
	var st: Array = []           # 0 on the landing, 1 in the air, 2 coming up, 3 out, 4 back, 5 up the ladder, 6 there
	var c: Array = []
	var form: Array = []
	var came: Array = []
	var pole: MeshInstance3D
	var rings: Array = []        # the splashes of the last second: [place, seconds]
	var home: Array = []         # where each one stood on the landing
	func _per() -> Array:
		return [st, c, form, home]
	func leave(k: int) -> void:
		if k < who.size():
			_ashore(k)
		super.leave(k)
		_renumber(came, k)
	## How far the water goes on straight out from the end of a landing (0 = no swimming here).
	static func reach_of(game: Game, venue: Festival.Venue) -> float:
		var far := 0.0
		for q in 12:
			var d := 0.3 + 0.15 * q
			var p := venue.at(1.0, ModelsSport.DECK_END + d)
			var tl := Vector2i(floori(p.x), floori(p.y))
			if game.terrain.tile(tl.x, tl.y) != Terrain.WATER or game.terrain.bridge.has(tl) or (game.occ.has(tl) and game.occ[tl] != venue.b):
				break
			far = d
		return far - 0.2 if far >= 0.9 else 0.0
	static func mark(k: int, n: int) -> Array:
		return [Vector2(1.0 + (k - (n - 1) * 0.5) * 0.27, ModelsSport.DECK_END - 0.14), 0.0]
	func _sync() -> void:
		while st.size() < who.size():
			st.append(0)
			c.append(-rng.randf_range(0.5, 4.0) if not fest else 0.0)
			form.append(rng.randf())
			home.append(clampf(local((who[home.size()] as Agents.Unit).pos).x, 0.62, 1.38))
	func busy(u: Agents.Unit) -> bool:
		var k := who.find(u)
		return k >= 0 and k < st.size() and int(st[k]) >= 1 and int(st[k]) <= 5
	func _x(k: int) -> float:
		return float(home[k]) if k < home.size() else 1.0
	## How high their feet are, so far through the leap (0..1).
	static func _leap_y(f: float) -> float:
		return lerpf(ModelsSport.DECK, Terrain.WATER_Y + TREAD_Y - 0.1, f * f) + 0.3 * sin(minf(f, 1.0) * PI)
	func _splash(p: Vector2, big: float) -> void:
		rings.append([p, 0.0])
		if big >= 1.0:   # (Splash: the same water as at the pool; they are grown up)
			Splash.of(g).leap(p, dir(0.0) * 0.7, 1.5, 0.8)
		else:
			Splash.of(g).hand(p, Vector2.ZERO, 0.7)
		sound("splash_leap" if big >= 1.0 else "net_splash", p, 0.5 * big)   # a whole body, or a hand
	func tick(dt: float) -> void:
		_sync()
		if pole == null:
			pole = thing(ModelsSport.pole_mesh())
			var pp := at(1.0, ModelsSport.DECK_END + reach + 0.16)
			pole.position = Vector3(pp.x, Terrain.WATER_Y, pp.y)
		want = ""
		var out := dir(0.0)
		for k in who.size():
			var u: Agents.Unit = who[k]
			c[k] = float(c[k]) + dt
			var x := _x(k)
			var sp := 0.5 * (0.9 + 0.12 * float(form[k]) + 0.1 * skill(u, 7, "jeti")) if fest else 0.42
			if fest and u == mine and int(st[k]) >= 3 and int(st[k]) <= 4:
				sp *= 1.0 + 0.12 * push
				want = "tap"
			match int(st[k]):
				0:
					var m := loc(Vector2(x, ModelsSport.DECK_END - 0.14))
					go(u, m, out, "idle" if not fest or t < 1.0 else "sprint_ready")
					u.lift = ModelsSport.DECK
					cue(u, Vector3(smoothstep(1.0, 1.6, t), 0, 0))
					if (fest and t > 2.4 + 0.12 * k) or (not fest and float(c[k]) > 0.0 and u.pos.distance_to(m) < 0.05):
						st[k] = 1
						c[k] = 0.0
				1:
					var f := float(c[k]) / 0.7
					var z := lerpf(ModelsSport.DECK_END - 0.14, ModelsSport.DECK_END + 0.42, minf(f, 1.0))
					put(u, loc(Vector2(x, z)), out, "jump_in")
					cue(u, Vector3(minf(f, 1.0), 0, 0))
					high(u, _leap_y(f))
					var was := f - dt / 0.7
					if f > 0.5 and _leap_y(f) <= Terrain.WATER_Y and _leap_y(was) > Terrain.WATER_Y:   # the feet touch the water
						_splash(u.pos, 1.0)
					if f >= 1.0:
						st[k] = 2
						c[k] = 0.0
				2:
					put(u, u.pos, out, "tread")
					if float(c[k]) >= 0.25 and float(c[k]) - dt < 0.25:   # up again, and the water runs off
						Splash.of(g).run_off(u.node.position + Vector3(0, 0.58, 0) * u.node.scale.y, 0.2, 1.3)
					high(u, Terrain.WATER_Y + lerpf(TREAD_Y - 0.1, TREAD_Y, minf(1.0, float(c[k]) * 2.0)))
					if float(c[k]) > (0.5 if fest else 1.6):
						st[k] = 3
						c[k] = 0.0
				3, 4:
					var going: bool = int(st[k]) == 3
					var goal := loc(Vector2(x * 0.5 + 0.5, ModelsSport.DECK_END + reach) if going else Vector2(1.0 + (x - 1.0) * 0.6, ModelsSport.DECK_END + 0.2))
					var left := goal - u.pos
					var far := left.length()
					put(u, u.pos + left / maxf(far, 0.001) * minf(far, sp * dt), left, "swim", sp)
					high(u, Terrain.WATER_Y + lerpf(TREAD_Y, SWIM_Y, minf(1.0, float(c[k]) * 2.5)))
					if far < 0.04:
						if going:
							st[k] = 4
							c[k] = 0.4
							_splash(u.pos, 0.5)
						else:
							st[k] = 5
							c[k] = 0.0
							came.append(k)
				5:   # up the ladder, one rung after another
					var f := clampf((float(c[k]) - 0.3 * came.find(k) * (1.0 if fest else 0.0)) / 1.5, 0.0, 1.0)
					put(u, loc(Vector2(1.0 + (x - 1.0) * 0.6 * (1.0 - f), lerpf(ModelsSport.DECK_END + 0.2, ModelsSport.DECK_END - 0.1, f))), -out, "ladder_climb" if f > 0.0 else "tread")
					high(u, lerpf(Terrain.WATER_Y + TREAD_Y, ModelsSport.DECK, f))
					if f >= 1.0:
						st[k] = 6
						c[k] = 0.0
						u.lift = ModelsSport.DECK
						u.sl = u.lift
				6:
					var m := loc(Vector2(x, ModelsSport.DECK_END - 0.3 - 0.2 * (came.find(k) if fest else 0)))
					var first: bool = not came.is_empty() and came[0] == k
					go(u, m, out, ("cheer" if first else ["clap", "wipe_brow", "laugh"][k % 3]) if fest else ["wipe_brow", "wave", "idle"][(k + int(t * 0.3)) % 3], 0.5)
					u.lift = ModelsSport.DECK
					if not fest and float(c[k]) > 5.0:
						st[k] = 0
						c[k] = -rng.randf_range(1.0, 4.0)
		for q in range(rings.size() - 1, -1, -1):
			var e: Array = rings[q]
			e[1] = float(e[1]) + dt
			if float(e[1]) > 0.9:
				rings.remove_at(q)
		if fest and not done and (came.size() >= who.size() and st.count(6) == who.size() or t > 70.0):
			_result()
	func _result() -> void:
		var sc: Array = []
		for k in who.size():
			var place := came.find(k)
			sc.append(-float(place) if place >= 0 else -99.0 + float(st[k]))
		_rank_by(sc)
		var top := 0
		for k in who.size():
			if float(sc[k]) > float(sc[top]):
				top = k
		best = who[top] if not who.is_empty() else null
		done = true
		want = ""
	func finish() -> void:
		if done:
			return
		_sync()
		for k in who.size():
			var u: Agents.Unit = who[k]
			if not came.has(k):
				came.append(k)
			st[k] = 6
			u.pos = loc(Vector2(_x(k), ModelsSport.DECK_END - 0.3))
			u.lift = ModelsSport.DECK
			u.sl = u.lift
		_result()
	## Nobody is left in the water when the game is taken away.
	func drop() -> void:
		for k in who.size():
			_ashore(k)
		super.drop()
	## Out of the water: on the planks if they are still of the party, on the bank if they are on their way home.
	func _ashore(k: int) -> void:
		var u: Agents.Unit = who[k]
		if k >= st.size() or int(st[k]) < 1 or int(st[k]) > 5 or not is_instance_valid(u.node):
			return
		var here := fest or (u.visit != null and u.state == "ev_at")
		u.pos = loc(Vector2(_x(k), ModelsSport.DECK_END - 0.3)) if here else loc(Vector2(_x(k), 0.4))
		u.lift = ModelsSport.DECK if here else 0.0
		u.sl = u.lift
		st[k] = 0
