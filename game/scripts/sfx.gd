class_name Sfx
extends Node
## Sound effects, music and the ambience that follows the time of day and the weather.

const NAMES := ["tap", "pop", "coin", "build", "good", "warn", "alarm", "win", "chop"]
var streams := {}
var pool: Array[AudioStreamPlayer] = []
var last := {}
var music: AudioStreamPlayer
var amb := {}
var sky: DaySky
var started := false

func _ready() -> void:
	for n: String in NAMES:
		streams[n] = load("res://assets/audio/%s.wav" % n)
	for k in 6:
		var p := AudioStreamPlayer.new()
		add_child(p)
		pool.append(p)
	music = _loop("music", -40.0)
	for n: String in ["day", "night", "rain"]:
		amb[n] = _loop(n, -60.0)

func _loop(n: String, db: float) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	var s: AudioStreamOggVorbis = load("res://assets/audio/%s.ogg" % n)
	s.loop = true
	p.stream = s
	p.volume_db = db
	add_child(p)
	return p

## Browsers only allow sound after the first tap, so nothing plays until the player presses Play.
func start() -> void:
	started = true
	music.play()
	for n: String in amb:
		(amb[n] as AudioStreamPlayer).play()

func apply() -> void:
	pass

func play(n: String) -> void:
	if not Prefs.sound or not started or not streams.has(n):
		return
	var now := Time.get_ticks_msec()
	if now - int(last.get(n, -1000)) < (140 if n == "pop" else 60):
		return
	last[n] = now
	for p in pool:
		if not p.playing:
			p.stream = streams[n]
			p.pitch_scale = randf_range(0.94, 1.06) if n in ["pop", "tap", "chop"] else 1.0
			p.volume_db = -4.0
			p.play()
			return

func _to(p: AudioStreamPlayer, target: float, dt: float) -> void:
	p.volume_db = move_toward(p.volume_db, target, dt * 30.0)

func _process(dt: float) -> void:
	if not started or sky == null:
		return
	_to(music, -9.0 if Prefs.music else -60.0, dt)
	var on := Prefs.sound
	_to(amb["day"], -12.0 if (on and sky.night < 0.4 and not sky.raining) else -60.0, dt)
	_to(amb["night"], -15.0 if (on and sky.night > 0.6 and not sky.raining) else -60.0, dt)
	_to(amb["rain"], -9.0 if (on and sky.raining) else -60.0, dt)
