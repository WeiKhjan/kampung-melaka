class_name Luck
extends RefCounted
## Luck and the clock, for everything that decides something. A player has the engine's own luck and the clock on the
## wall. A check can ask for the same luck and the same pace every time (tools/check.sh does):
##   --seed=N     every die that is thrown comes from N, also those that things carry with them (dice)
##   --steady=60  the clock counts pictures, sixty to the second, and not the time that has really passed; to be used
##                with the engine's own --fixed-fps 60, so that a busy machine plays the same game as an idle one, only slower
## Two runs with the same of both do the same, as far as nothing outside the game (a server, another program) has a part in it.

static var steady := 0.0   # pictures to the second of the game's time; 0: the clock on the wall
static var fixed := false
static var _seed := 0
static var _n := 0

static func _static_init() -> void:
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--steady="):
			steady = maxf(float(a.substr(9)), 0.0)

## The same luck from here on (main.gd, for --seed=N).
static func begin(n: int) -> void:
	fixed = true
	_seed = n
	_n = 0
	seed(n)

## A die of one's own: the luck of the kampung is not touched by it.
static func dice() -> RandomNumberGenerator:
	var r := RandomNumberGenerator.new()
	if fixed:
		_n += 1
		r.seed = hash([_seed, _n])
	else:
		r.randomize()
	return r

## Milliseconds since the start, for what is to happen after a while of real time, however fast the game's own runs.
static func ms() -> int:
	return int(Engine.get_process_frames() * 1000.0 / steady) if steady > 0.0 else Time.get_ticks_msec()

static func usec() -> int:
	return int(Engine.get_process_frames() * 1000000.0 / steady) if steady > 0.0 else Time.get_ticks_usec()

## The date, in seconds: what a save is stamped with, and how long the player was away.
static func date() -> float:
	return 1767225600.0 + Engine.get_process_frames() / steady if steady > 0.0 else Time.get_unix_time_from_system()
