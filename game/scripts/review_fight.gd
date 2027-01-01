class_name ReviewFight
extends RefCounted
## Part of --check=fight: a fight as two parts that belong together. The tiger crouches before her blow, leaps, touches, lands;
## whoever she goes for has stepped aside by then, staggers after it and is steady again; both stand still at the touch. The
## same, smaller, for raiders with swords. And it is drawn only: the same luck gives the same blows at the same moments, with
## the same harm, whether any of this is shown or not.

const STEP := 1.0 / 30.0

## One fight of `secs` between new people, by itself: [what happened, one line each; the blows, as they were seen].
static func _bout(m: Node, tiger: bool, seed_: int, secs: float, plain: bool) -> Array:
	var a: Agents = m.game.agents
	var at := ReviewFeet.open(m, Vector2(Terrain.N, Terrain.N) * 0.5, 1.6)
	var kept := [a.foes.duplicate(), a.guards.duplicate(), a.heroes.duplicate(), a.clock]
	a.foes.clear()
	a.guards.clear()
	a.heroes.clear()
	Fight._ring = []
	Fight.plain = plain
	seed(seed_)
	a.clock = 100.0
	var people := a._people
	a._people = 50000   # (the same people both times: how they walk goes by their number)
	for k in 1 if tiger else 2:
		var f: Agents.Unit = a._unit("harimau", "tiger", at, 0, true) if tiger else a._unit("lanun", "lanun", at + Vector2(0.5 * k, 0), k)
		f.state = "loot"
		f.timer = 999.0
		f.hp = 9000.0
		f.hp_max = 9000.0
		f.atk = 10.0 if tiger else 5.0
		f.speed = 1.4
		f.origin = at
		if tiger:
			f.node.scale = Vector3.ONE * 1.25
		a.foes.append(f)
	for k in 2:
		var u := a._unit("pendekar", "pendekar", at + Vector2(-0.6 + 0.4 * k, 1.0), k)
		u.hp = 9000.0
		u.hp_max = 9000.0
		u.atk = 6.0
		u.speed = 1.5
		u.state = "idle"
		a.guards.append(u)
	var all: Array = a.foes + a.guards
	var hp: Array = all.map(func(u: Agents.Unit) -> float: return u.hp)
	var told: PackedStringArray = []
	var blows: Array = []
	var open := {}           # striker -> the blow under way
	var was := {}
	for q in int(secs / STEP):
		a.clock += STEP
		Fight.berths(a, STEP)
		for u: Agents.Unit in a.guards:
			a._fighter(u, STEP, "silat")
			a._animate(u, STEP)
		a._foes(STEP)
		Fight.clear(a)
		for k in all.size():
			var u: Agents.Unit = all[k]
			if u.hp != hp[k]:
				told.append("%d: %d %.3f" % [q, k, hp[k] - u.hp])
				hp[k] = u.hp
			if u.swing >= 0.0 and float(was.get(u, -1.0)) < 0.0:
				told.append("%d: %d begins %s" % [q, k, u.swing_kind])
				open[u] = {"by": u, "on": u.swing_foe, "kind": u.swing_kind, "coil": u.coil, "aside": 0.0, "high": 0.0, "hp": u.swing_foe.hp,
					"touch": -1.0, "stood": 0, "hop": 0.0, "stagger": -1.0, "steady": -1.0, "t": 0.0, "at": 0.0}
				blows.append(open[u])
			was[u] = u.swing
		for b: Dictionary in blows:
			if b.t > 2.0:
				continue
			b.t += STEP
			var s: Agents.Unit = b.by
			var v: Agents.Unit = b.on
			if b.touch < 0.0:
				b.high = maxf(b.high, s.hop)
				if s.swing >= 0.0:
					b.aside = v.dodge.length()
				if s.swing < 0.0:   # (knocked out of his hand, or out of reach)
					b.t = 9.0
				elif v.hp < b.hp and s.swing >= float(Fight.CONTACT[b.kind]):
					b.touch = b.t
					b.at = s.swing   # (her own clock: it stands still while she is struck herself)
					b.hop = s.hop
					b.still = [s.node.position, v.pos + v.push]
			else:
				if b.stagger < 0.0 and v.anim == "flinch":
					b.stagger = b.t
				if b.stagger > 0.0 and b.steady < 0.0 and v.anim != "flinch":
					b.steady = b.t
				b.stood += int(s.stop > 0.0 and v.stop > 0.0)
				if s.swing < 0.0 and not b.has("down"):
					b.down = s.hop
	for u: Agents.Unit in all:
		u.node.queue_free()
		u.gone = true
	a.foes.assign(kept[0])
	a.guards.assign(kept[1])
	a.heroes.assign(kept[2])
	a.clock = kept[3]
	a._people = people
	Fight._ring = []
	Fight.plain = false
	return [told, blows]

static func _mean(l: Array, key: String) -> float:
	var t := 0.0
	for b: Dictionary in l:
		t += float(b[key])
	return t / maxi(1, l.size())

static func pairs(m: Node) -> int:
	var bad := 0
	var was := Agents.HEADLESS
	var ran: bool = m.game.is_processing()
	Agents.HEADLESS = false
	m.game.set_process(false)
	var photo := Anim.photo
	Anim.photo = Vector4(Terrain.N * 0.5, 0, Terrain.N * 0.5, 500)
	var s0: int = m.arg("seed", "1").to_int()
	for tiger: bool in [true, false]:
		var shown := _bout(m, tiger, 4200 + s0, 60.0 if tiger else 120.0, false)
		var plain := _bout(m, tiger, 4200 + s0, 60.0 if tiger else 120.0, true)
		var who := "tiger" if tiger else "raider"
		var l: Array = shown[1].filter(func(b: Dictionary) -> bool: return (b.by.role == "tiger" if tiger else b.by.role == "lanun") and b.touch > 0.0 and b.t > 2.0 and b.t < 8.0)
		var up: Array = l.filter(func(b: Dictionary) -> bool: return b.steady > 0.0)
		var wrong := 0
		var late := 0.0
		for b: Dictionary in l:   # the touch on its moment, both still, then he staggers, then he is steady
			var c: float = Fight.CONTACT[b.kind]
			var off: bool = b.at - c > STEP + 0.001 or b.aside < 0.02 or b.stood < 1 or b.stagger < b.touch or b.stagger > b.touch + 0.12 or (b.steady > 0.0 and b.steady - b.touch < 0.25)
			off = off or (tiger and (b.coil < 0.5 or b.high < 0.12 or float(b.get("down", 0.0)) > 0.001))
			wrong += int(off)
			late = maxf(late, b.at - c)
			if off and m.arg("only") == "pairs":
				print("FIGHT   touch %.2f (at %.2f) aside %.2f still %d stagger %.2f steady %.2f crouch %.2f high %.2f down %.3f" % [b.touch, b.at, b.aside, b.stood, b.stagger, b.steady, b.coil, b.high, float(b.get("down", 0.0))])
		print("FIGHT pair, %s: %d blows that touch, %d out of order; crouched %.2f before it, %.2f high in the leap; he has stepped %.2f aside by the touch, at most %.3f s late on the moment of it, both stand still for %.2f s; he staggers %.2f s after it, is steady again after %.2f" % [
			who, l.size(), wrong, _mean(l, "coil"), _mean(l, "high"), _mean(l, "aside"), late, _mean(l, "stood") * STEP, _mean(l, "stagger") - _mean(l, "touch"), _mean(up, "steady") - _mean(up, "touch")])
		if l.size() < (15 if tiger else 6) or wrong * 10 > l.size() or _mean(l, "aside") < (0.07 if tiger else 0.03):
			bad += 1
		print("FIGHT pair, %s: the same luck without any of it: %d blows and hurts, %s" % [who, plain[0].size(), "each the same, at the same moment" if plain[0] == shown[0] else "NOT the same"])
		if plain[0] != shown[0] or plain[0].size() < 40:
			bad += 1
			for k in mini(plain[0].size(), shown[0].size()):
				if plain[0][k] != shown[0][k]:
					print("FIGHT   first at %s | %s" % [shown[0][k], plain[0][k]])
					break
	Anim.photo = photo
	Agents.HEADLESS = was
	m.game.set_process(ran)
	return bad
