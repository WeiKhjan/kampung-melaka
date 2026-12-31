class_name Turns
extends RefCounted
## Whose turn it is to be thought through. In a browser the game runs on one thread and its scripts take one and a half
## times to twice as long as in the app: in a big town the people alone took more than a picture's whole time. So when
## the pictures come too slowly AND it is the people who take the time (both are measured), those whom nobody sees, or
## who are only a few pixels tall, are thought through every second to fourth picture, taking turns, with the time in
## between saved up for them (Agents._later). Whoever is near and in the picture has every picture, as always.
##
## `every` is how many pictures the farthest wait for their turn; 1 = nobody waits: then not a line of this is run.
## Only in a player's own game on a screen (`allowed`, set by Main): never in checks, pictures and the automatic player,
## unless one asks for it (`force`), and never in a short run (Cabaran), whose clock is the same for everybody.

const MOST := 4              # pictures between two turns, at most
const OWED := 0.2            # seconds of the game saved up for one person, at most (the longest step the game ever takes)
const SHORT := 0.9           # under this share of the wanted rate the pictures come too slowly...
const SHORT_FOR := 0.8       # ...for so many seconds: one step up
const WEIGHTY := 0.2         # of the time of one picture goes into the people: less is not worth it
const LIGHT := 0.06          # ...and under this they need no turns, however slow the pictures are (it is something else)
const HOLDS := 0.965         # at this share the rate holds...
const HOLDS_FOR := 6.0       # ...for so many seconds: one step down, as a trial
const PATIENCE := 160.0      # each trial that fails makes the next wait twice as long, up to this
const LONG := 1000.0         # no trial lately

static var allowed := false
static var force := 0        # checks: so many pictures between turns, whatever is measured (0: measured)
static var every := 1
static var _gap := 0.0       # seconds a picture, smoothed
static var _cost := 0.0      # seconds the people take of one picture, smoothed
static var _short := 0.0
static var _well := 0.0
static var _hold := HOLDS_FOR
static var _since := LONG    # seconds since the last step down

static func now() -> int:
	return force if force > 0 else every

static func reset() -> void:
	every = 1
	_gap = 0.0
	_cost = 0.0
	_short = 0.0
	_well = 0.0
	_hold = HOLDS_FOR
	_since = LONG

## One picture took `real` seconds, `people` of them in Agents.tick; `want` is the rate that is wanted. `saver`: the player
## (or the speed check) has chosen the smooth setting: there it goes all the way at once.
static func judge(real: float, people: float, want: float, saver := false) -> void:
	if not allowed or real <= 0.0 or real > 0.5:   # (back from another app, or a long piece of work)
		return
	_gap = real if _gap <= 0.0 else lerpf(_gap, real, 0.08)
	_cost = people if _cost <= 0.0 else lerpf(_cost, people, 0.08)
	_since += real
	if _gap * want > 1.0 / SHORT and (every == 1 or _cost * want > LIGHT):
		_well = 0.0
		_short += real
		if _short < SHORT_FOR or every >= MOST or _cost * want < WEIGHTY:
			return
		_short = 0.0
		if _since < 12.0:   # (the trial did not hold)
			_hold = minf(_hold * 2.0, PATIENCE)
			_since = LONG   # (counted once, however many steps up follow)
		every = MOST if saver else every + 1
	else:
		_short = maxf(0.0, _short - real)
		_well = _well + real if _gap * want < 1.0 / HOLDS or _cost * want <= LIGHT else 0.0
		if every > 1 and _well > _hold:
			every -= 1
			_well = 0.0
			_since = 0.0
