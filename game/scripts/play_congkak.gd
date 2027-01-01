class_name PlayCongkak
extends Play
## A round of congkak with one's own fingers (the deed "play" at the congkak board), against one's wife or husband, or
## else a friend or whoever is nearest. A small board: five holes a side with four seeds each, and a house at either end.
##
## The rules, made simple: tap one of your holes; its seeds are sown one by one round the board (your row, your house,
## the other row; never the other's house). Does the last seed fall into your house, you go again. Does it fall into an
## empty hole of your own with seeds across from it, both go to your house. When whoever is to move has nothing left to
## sow, each keeps what lies on their side, and the round is over. Nobody "wins" in words: both are glad of the game.
## The other one plays quickly and not too cleverly. It can be left at any moment.
##
## `pits`: 0..4 the player's holes from right to left, 5 their house (on the left), 6..10 the other's holes from left to
## right, 11 the other's house (on the right). Sowing goes up the numbers.

const HOLES := 5
const SEEDS := 4
const MINE := 5              # the houses
const THEIRS := 11
const SOW := 0.17            # seconds between two seeds from the player's hand...
const SOW_THEIRS := 0.11     # ...and from the other's
const THINK := 0.75          # how long the other looks at the board
const AFTER := 2.2           # the board as it ended stays for this long
const HUES := [Color("3f8fd0"), Color("f2e6b8"), Color("c63a2b"), Color("3aa66a")]
const WOOD := Color("8f5a30")
const HINT := ["点你这排的一个洞。最后一颗落进家里，再走一回！", "Tap a hole in your row. Last seed in your house: go again!", "Sentuh satu lubang di baris kau. Biji terakhir masuk rumah: jalan lagi!"]
const SAY := {
	"theirs": ["{who}在撒子……", "{who} is sowing…", "{who} sedang menabur…"],
	"again": ["落进家里了：再走一回！", "Into your house: go again!", "Masuk rumah: jalan lagi!"],
	"take": ["空洞对面的子，一起带回家！", "An empty hole: the seeds across come home with it!", "Lubang kosong: biji di seberang ikut pulang!"],
	"done": ["一盘下完了。", "The round is done.", "Habis sepusingan."],
	"you": ["你", "You", "Kau"],
	"friend": ["邻居", "A neighbour", "Jiran"],
}
const WORDS := {
	"done": ["一盘下完：你 {a} 颗，{who} {b} 颗。两个人笑着把贝壳又摆好。", "The round is done: {a} seeds for you, {b} for {who}. You both laugh and set the shells out again.", "Habis sepusingan: kau {a} biji, {who} {b} biji. Dua-dua ketawa sambil menyusun semula buahnya."],
	"left": ["下到一半就收了。“下回接着来！”{who}笑着说。", "You leave the board half played. “We will finish it next time!” says {who}, smiling.", "Papan ditinggalkan separuh jalan. “Lain kali kita sambung!” kata {who} sambil tersenyum."],
}

var pits := PackedInt32Array()
var turn := 0                # 0 the player, 1 the other
var hand := 0                # seeds still in the hand that is sowing
var at := -1                 # the hole the hand is over
var done := false            # the round has been played to its end
var opp: Agents.Unit         # whom it is played with (null: a neighbour without a name)
var moves := 0               # sowings by the player
var box: PanelContainer
var board: Control
var note: Label
var _t := 0.0                # until the next seed, or until the other moves
var _flash := 0.0            # the hole a seed has just dropped into lights up
var _msg := "hint"
var _glow := 0.0
var _end_t := 0.0
var _key := ""
var _rects: Array = []       # where each pit is on the board: [centre, half its width, half its height], by its number
var _tall := false           # an upright screen: the board takes its whole width, with long holes for a thumb
var _name: Label
var _rng := Luck.dice()

func _begin(u: Agents.Unit) -> void:
	button = false
	pits.resize(12)
	for i in 12:
		pits[i] = 0 if i == MINE or i == THEIRS else SEEDS
	opp = _partner(u)
	box = PanelContainer.new()
	box.mouse_filter = Control.MOUSE_FILTER_STOP
	w.root.add_child(box)
	_build()

## Their wife or husband if they are about, else the closest friend, else whoever is nearest.
func _partner(u: Agents.Unit) -> Agents.Unit:
	var a = g.agents
	if u.wed != 0:
		var m = a.by_pid(u.wed)
		if m != null and not m.gone and Walk.has_life(m) and m.ill <= 0.0:
			return m
	if g.bonds.is_me(u):
		for m: Agents.Unit in g.bonds.circle():
			if not m.gone and m.age == u.age and m.ill <= 0.0:
				return m
	var best: Agents.Unit = null
	for l: Array in [a.folk, a.kin]:
		for m: Agents.Unit in l:
			if m == u or m.gone or not Walk.has_life(m) or not m.node.visible or m.ill > 0.0 or (m.age == 0) != (u.age == 0):
				continue
			if best == null or m.pos.distance_to(u.pos) < best.pos.distance_to(u.pos):
				best = m
	return best

func _who() -> String:
	return g.agents.name_of(opp) if opp != null and not opp.gone else SAY["friend"][L.lang]

# ---------- the rules ----------

func _next(i: int, side: int) -> int:
	i = (i + 1) % 12
	if i == (THEIRS if side == 0 else MINE):
		i = (i + 1) % 12
	return i

func _own(i: int, side: int) -> bool:
	return (i >= 0 and i < HOLES) if side == 0 else (i > MINE and i < THEIRS)

## The holes a side can sow from.
func open(side: int) -> Array:
	var l: Array = []
	for i in (range(0, HOLES) if side == 0 else range(MINE + 1, THEIRS)):
		if pits[i] > 0:
			l.append(i)
	return l

## Where the last seed from hole i would fall.
func lands(i: int, side: int) -> int:
	var q := i
	for k in pits[i]:
		q = _next(q, side)
	return q

## Is hole i a good one to tap: another go, or seeds brought home from across.
func good(i: int, side: int) -> bool:
	if pits[i] <= 0:
		return false
	var q := lands(i, side)
	if q == (MINE if side == 0 else THEIRS):
		return true
	return _own(q, side) and pits[q] == 0 and pits[i] < 11 and pits[10 - q] > 0

## The player (or the other) takes up the seeds of a hole. False if it is not theirs to take.
func tap(i: int) -> bool:
	if done or hand > 0 or not _own(i, turn) or pits[i] <= 0:
		return false
	hand = pits[i]
	pits[i] = 0
	at = i
	_t = 0.12
	if turn == 0:
		moves += 1
		_msg = ""
	_key = ""
	board.queue_redraw()
	return true

func _drop() -> void:
	at = _next(at, turn)
	pits[at] += 1
	hand -= 1
	_flash = 1.0
	ping("click", 0.9 if turn == 0 else 0.6)
	if hand > 0:
		return
	var house := MINE if turn == 0 else THEIRS
	if at == house:   # another go
		if turn == 0:
			_msg = "again"
			ping("3", 0.7)
		_t = THINK
	else:
		if _own(at, turn) and pits[at] == 1 and pits[10 - at] > 0:   # an empty hole of one's own: what lies across comes home
			pits[house] += pits[at] + pits[10 - at]
			pits[at] = 0
			pits[10 - at] = 0
			if turn == 0:
				_msg = "take"
				ping("4", 0.7)
		turn = 1 - turn
		_t = THINK * 2.0 if _msg == "take" else THINK   # (time to read what has just happened; then it is theirs)
		if turn == 1 and _msg == "":
			_msg = "theirs"
	if open(turn).is_empty():   # nothing left to sow: each keeps their own side
		for i in 12:
			if i != MINE and i != THEIRS:
				pits[MINE if i < MINE else THEIRS] += pits[i]
				pits[i] = 0
		done = true
		_msg = "done"
		_end_t = AFTER
		ping("5", 0.8)
	_key = ""

## The other's move: now and then the good one, mostly whatever takes their fancy.
func _their_move() -> void:
	var l := open(1)
	if l.is_empty():
		return
	var pick: int = l[_rng.randi() % l.size()]
	if _rng.randf() < 0.4:
		for i: int in l:
			if good(i, 1):
				pick = i
				break
	tap(pick)

func _step(_u: Agents.Unit, dt: float) -> void:
	_glow += dt
	_flash = maxf(0.0, _flash - dt * 3.5)
	if done:
		_end_t -= dt
		if _end_t <= 0.0:
			over = true
	elif hand > 0:
		_t -= dt
		if _t <= 0.0:
			_t = SOW if turn == 0 else SOW_THEIRS
			_drop()
	elif turn == 1:
		_t -= dt
		if _t <= 0.0:
			if _msg != "theirs":
				_msg = "theirs"
				_key = ""
			_their_move()
	elif _msg == "theirs":
		_msg = ""
		_key = ""
	_lay()
	board.queue_redraw()

# ---------- the board on the screen ----------

func _build() -> void:
	box.add_theme_stylebox_override("panel", ui.sbox(Color(UI.PAPER, 0.97), UI.R_PANEL, UI.TEAK, 3, 7))
	var col := ui.vbox(6)
	box.add_child(col)
	var head := ui.hbox(8)
	col.add_child(head)
	if opp != null:
		head.add_child(ui.pic(Walk.face_key(opp), 56 if w.root.get_viewport_rect().size.x < w.root.get_viewport_rect().size.y else 40, true))
	_name = ui.lbl(_who(), 19, UI.MAROON)
	_name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_name.clip_text = true
	head.add_child(_name)
	var x := ui.ibtn("close", func() -> void: w._do("done"), 1)
	if w.root.get_viewport_rect().size.x < w.root.get_viewport_rect().size.y:
		x.custom_minimum_size = Vector2(76, 64)
	head.add_child(x)
	board = Control.new()
	board.mouse_filter = Control.MOUSE_FILTER_STOP
	board.draw.connect(_draw)
	board.gui_input.connect(_touch)
	col.add_child(board)
	var foot := ui.hbox(8)
	col.add_child(foot)
	foot.add_child(ui.pic(Walk.face_key(w.who), 56 if w.root.get_viewport_rect().size.x < w.root.get_viewport_rect().size.y else 40, true))
	note = ui.lbl("", 16, UI.INK, true)
	note.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	foot.add_child(note)

func _lay() -> void:
	var s := w.root.get_viewport_rect().size
	box.visible = not ui.hidden and not w.shy
	_tall = s.x < s.y
	var bw := s.x - 28.0 if _tall else minf(560.0, s.x - 30.0)
	var key := "%d|%s|%d|%d|%s" % [int(bw), _msg, L.lang, turn, str(_tall)]
	if key != _key:
		_key = key
		board.custom_minimum_size = Vector2(bw, bw * 0.64 if _tall else maxf(168.0, bw * 0.44))
		note.custom_minimum_size = Vector2(bw - 76.0 if _tall else bw - 60.0, 66.0 if _tall else 44.0)
		note.add_theme_font_size_override("font_size", 24 if _tall else 16)
		_name.add_theme_font_size_override("font_size", 27 if _tall else 19)
		var text: String = HINT[L.lang]
		if _msg != "hint" and _msg != "":
			text = (SAY[_msg][L.lang] as String).format({"who": _who()})
		elif _msg == "" and moves > 2:
			text = ""
		note.text = text
		box.reset_size()
	box.position = Vector2((s.x - box.size.x) * 0.5, maxf(ui._top_bottom + 6.0, (s.y - box.size.y) * 0.5 - 20.0))

## Where the pits are, for the size the board has now.
func _measure() -> void:
	var s := board.size
	var house := s.x * (0.12 if _tall else 0.13)
	var step := (s.x - house * 2.0) / HOLES
	var r := minf(step * 0.45, s.y * 0.21)
	var ry := minf(r * 1.45, s.y * 0.16) if _tall else r
	_rects.resize(12)
	for i in HOLES:
		_rects[i] = [Vector2(house + step * (HOLES - 1 - i + 0.5), s.y * 0.73), r, ry]
		_rects[MINE + 1 + i] = [Vector2(house + step * (i + 0.5), s.y * 0.27), r, ry]
	_rects[MINE] = [Vector2(house * 0.52, s.y * 0.5), house * 0.4, s.y * 0.36]
	_rects[THEIRS] = [Vector2(s.x - house * 0.52, s.y * 0.5), house * 0.4, s.y * 0.36]

func _touch(ev: InputEvent) -> void:
	var down: bool = (ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT) or (ev is InputEventScreenTouch and ev.pressed)
	if not down or turn != 0 or hand > 0 or done:
		return
	_measure()
	var q: Vector2 = ev.position
	var step := (board.size.x - board.size.x * (0.24 if _tall else 0.26)) / HOLES
	for i in HOLES:   # the whole lower half of its column counts: a thumb is bigger than a hole
		var c: Vector2 = _rects[i][0]
		if absf(q.x - c.x) <= step * 0.5 and q.y > board.size.y * 0.5:
			if tap(i):
				board.accept_event()
			return

## The middle of hole i on the screen (for whoever wants to put a finger on it).
func spot(i: int) -> Vector2:
	_measure()
	return board.global_position + (_rects[i][0] as Vector2)

func _draw() -> void:
	_measure()
	var font: Font = ui.font if ui.font != null else ThemeDB.fallback_font
	var s := board.size
	board.draw_style_box(ui.sbox(WOOD, int(s.y * 0.3), WOOD.darkened(0.35), 3, 0), Rect2(Vector2.ZERO, s))
	var pulse := 0.5 + 0.5 * sin(_glow * 3.2)
	for i in 12:
		var c: Vector2 = _rects[i][0]
		var r: float = _rects[i][1]
		var ry: float = _rects[i][2]
		var is_house := i == MINE or i == THEIRS
		var mine := i <= MINE
		if is_house:   # a long hollow
			_hollow(c, r, ry, WOOD.darkened(0.45), UI.GOLD if mine else WOOD.darkened(0.6))
		else:
			if mine and turn == 0 and hand == 0 and not done and pits[i] > 0:   # the player's to tap: a ring, a warmer one where it is good
				var fine := good(i, 0)
				_hollow(c, r + 5.0, ry + 5.0, Color(UI.GOLD, (0.5 + 0.5 * pulse) if fine else 0.28))
			_hollow(c, r, ry, WOOD.darkened(0.45))
		if i == at and _flash > 0.0:
			_hollow(c, r + 3.0, ry + 3.0, Color(1.0, 0.95, 0.75, _flash * 0.6))
		_seeds(c, r if not is_house else r * 0.92, ry if not is_house else r * 0.92 * 2.2, pits[i], i, is_house)
		var n := str(pits[i])
		var fs := (38 if _tall else 22) if is_house else (30 if _tall else 16)
		var w_ := font.get_string_size(n, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		var ty := c.y + ry + fs + 1.0 if (mine and not is_house) else c.y - ry - 5.0
		if is_house:
			ty = c.y - s.y * 0.36 - 5.0 if not mine else c.y + s.y * 0.36 + fs
			ty = clampf(ty, fs, s.y - 3.0)
			if _tall:   # no room beside the house on a narrow board: its count stands in it, at its own end
				ty = c.y + ry - 10.0 if mine else c.y - ry + fs + 2.0
		board.draw_string(font, Vector2(c.x - w_ * 0.5, ty), n, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, UI.CREAM)
	if hand > 0 and at >= 0:   # the hand with what is left in it, over the hole it has come to
		var c: Vector2 = _rects[at][0]
		var up := Vector2(0, -(_rects[at][2] as float) * 0.9)
		var fs := 26 if _tall else 16
		board.draw_circle(c + up, fs * 0.8, Color(UI.INK, 0.82), true, -1.0, true)
		var n := str(hand)
		var w_ := font.get_string_size(n, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		board.draw_string(font, c + up + Vector2(-w_ * 0.5, fs * 0.36), n, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, UI.CREAM)

## A hole in the wood: round, or long where the screen is upright.
func _hollow(c: Vector2, r: float, ry: float, col: Color, rim := Color(0, 0, 0, 0)) -> void:
	if absf(ry - r) < 0.5 and rim.a == 0.0:
		board.draw_circle(c, r, col, true, -1.0, true)
	else:
		board.draw_style_box(ui.sbox(col, int(r), rim, 3 if rim.a > 0.0 else 0, 0), Rect2(c - Vector2(r, ry), Vector2(r, ry) * 2.0))

## The seeds of a pit, laid out as they would lie: a ring, then a ring round that.
func _seeds(c: Vector2, r: float, ry: float, n: int, pit: int, house: bool) -> void:
	var sr := clampf(r * 0.2, 3.5, 12.0 if _tall else 7.0)
	for k in mini(n, 24 if house else 12):
		var a := k * 2.39996 + pit
		var d := sqrt((k + 0.5) / (24.0 if house else 12.0)) * (r - sr - 1.0)
		var q := c + Vector2(cos(a) * d, sin(a) * d * ry / r)
		board.draw_circle(q + Vector2(0.7, 1.0), sr, Color(0, 0, 0, 0.3), true, -1.0, true)
		board.draw_circle(q, sr, HUES[(k + pit * 3) % HUES.size()], true, -1.0, true)
		board.draw_circle(q - Vector2(sr, sr) * 0.3, sr * 0.3, Color(1, 1, 1, 0.55), true, -1.0, true)

# ---------- the end of it ----------

func _end(u: Agents.Unit) -> String:
	jot(u, "do_congkak")
	if opp != null and not opp.gone and g.bonds.is_me(u) and moves > 0:   # a game together brings two people closer, once a day
		var key := "congkak:%d" % opp.pid
		if not g.bonds._today.has(key):
			g.bonds._today[key] = true
			g.bonds.add(opp, Bonds.TALK_LIKED if done else Bonds.TALK)
	var who := _who()
	if done:
		return (WORDS["done"][L.lang] as String).format({"a": pits[MINE], "b": pits[THEIRS], "who": who})
	return (WORDS["left"][L.lang] as String).format({"who": who})

func _stop() -> void:
	if is_instance_valid(box):
		box.queue_free()
	hush()
