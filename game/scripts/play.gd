class_name Play
extends RefCounted
## A deed that is played with one's own hands instead of watched: the kite (PlayWau) and the congkak board (PlayCongkak).
## Walk begins one when a deed of Deeds has "play": "<kind>", steps it while the deed lasts and asks it for its last word.
## Nothing can be lost in any of them: no score to beat, no clock. It ends when the player has had enough (the button),
## when the game itself is over, or after the deed's "secs", which is only there so that nobody is left at it for ever.
##
## ===== A NEW ONE =====  a script that extends Play, a line in make(), its name in KINDS, and "play" in the deed.

const KINDS := ["wau", "congkak"]

var w: Walk
var g: Game
var ui: UI
var b: Game.Bld              # where it is played
var over := false            # it has come to its own end: Walk winds the deed up
var facing := Vector2.ZERO   # which way whoever plays is to look (ZERO: as the deed says)
var stick := false           # the thumb steers it (otherwise the stick is put away for the while)
var button := true           # Walk shows a button to end it (false: the game has its own)
var own_view := false        # it frames the picture itself: the walker's nearer view (WalkCam) steps back for the while
var bye := "act_stop"        # what that button says (a key of lang.gd)

static func make(kind: String) -> Play:
	match kind:
		"wau": return Later.of("play_wau").new()
		"congkak": return Later.of("play_congkak").new()
	return null

func begin(walk: Walk, at: Game.Bld) -> void:
	w = walk
	g = walk.g
	ui = walk.ui
	b = at
	_begin(walk.who)

## Each frame while it lasts (dt: real seconds).
func step(u: Agents.Unit, dt: float) -> void:
	_step(u, dt)

## It is over: what it leaves behind (friendship, a line in the diary), and the kind word about it, in the player's language.
func end(u: Agents.Unit) -> String:
	return _end(u)

## Everything it put on the screen and into the world is taken away again. Called however it ends.
func stop() -> void:
	_stop()

func _begin(_u: Agents.Unit) -> void:
	pass

func _step(_u: Agents.Unit, _dt: float) -> void:
	pass

func _end(_u: Agents.Unit) -> String:
	return ""

func _stop() -> void:
	pass

## A line for the diary on their card ("do_..." of lang.gd), as Moments writes them for everybody else.
func jot(u: Agents.Unit, key: String) -> void:
	if not u.diary.is_empty() and (u.diary[-1] as Array)[1] == key:
		return
	u.diary.append([g.sky.t, key])
	if u.diary.size() > Moments.DIARY:
		u.diary.pop_front()

# ---------- small sounds, made here: a soft note for each of five steps of a scale, and the click of a seed ----------

const NOTES := [523.25, 587.33, 659.25, 783.99, 880.0, 1046.5]   # do re mi so la do: whatever follows whatever, it sounds well
const RATE := 22050
static var _tones := {}
var _voices: Array[AudioStreamPlayer] = []
var _voice := 0

static func _tone(key: String) -> AudioStreamWAV:
	if _tones.has(key):
		return _tones[key]
	var click := key == "click"
	var secs := 0.07 if click else 0.9
	var hz: float = 1500.0 if click else NOTES[int(key)]
	var n := int(secs * RATE)
	var data := PackedByteArray()
	data.resize(n * 2)
	var seed_ := 12345
	for i in n:
		var t := float(i) / RATE
		var v := 0.0
		if click:   # a shell on wood: a knock with a little grit in it
			seed_ = (seed_ * 1103515245 + 12345) & 0x7fffffff
			v = (sin(t * hz * TAU) * 0.6 + sin(t * 640.0 * TAU) * 0.5 + (float(seed_ % 2000) / 1000.0 - 1.0) * 0.35) * exp(-t * 70.0)
		else:       # a small bell
			v = (sin(t * hz * TAU) + sin(t * hz * 2.0 * TAU) * 0.3 * exp(-t * 9.0) + sin(t * hz * 3.01 * TAU) * 0.12 * exp(-t * 14.0)) * exp(-t * 4.5) * minf(1.0, t * 400.0) * 0.6
		data.encode_s16(i * 2, int(clampf(v, -1.0, 1.0) * 30000.0))
	var s := AudioStreamWAV.new()
	s.format = AudioStreamWAV.FORMAT_16_BITS
	s.mix_rate = RATE
	s.stereo = false
	s.data = data
	_tones[key] = s
	return s

## "click", or the number of a note. Quiet when the game's sound is off or has not begun.
func ping(key: String, gain := 1.0) -> void:
	var sfx: Sfx = w.main.sfx
	if sfx == null or not sfx.started or not Prefs.sound or sfx.vol_ui <= 0.001:
		return
	if _voices.is_empty():
		for k in 3:
			var p := AudioStreamPlayer.new()
			w.add_child(p)
			_voices.append(p)
	var p := _voices[_voice]
	_voice = (_voice + 1) % _voices.size()
	p.stream = _tone(key)
	p.volume_db = linear_to_db(maxf(0.001, sfx.vol_ui * gain)) - 9.0
	p.play()

func hush() -> void:
	for p in _voices:
		p.queue_free()
	_voices.clear()
