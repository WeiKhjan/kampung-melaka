class_name PaintPace
extends RefCounted
## How finely the land is painted on a big window, and how evenly its pictures follow one another. Two things, both for the computer whose
## graphics are not up to its screen: a laptop with a screen of five million points and the small graphics chip inside its processor.
##
## 1. The points. What lies on the land is painted at its own size and then spread over the window; signs and letters are always as sharp as the
##    screen. An ordinary window goes down to 0.84 at most, as it always did. One of very many points may go further, until about as many are
##    painted as an ordinary screen has; and on a chip known to be a small one it begins there, rather than stumbling for a quarter of a minute.
## 2. The beat. Thirty-four pictures a second on a screen that shows sixty are one short and one long, and the eye sees the limp, not the number.
##    When the rate stays between two steps of the screen with nothing left to take away, the pictures are held to the slower of the two: most
##    of them then stay as long as the one before.
##    Now and then, and less and less often, it is tried whether more can be had after all.

const USUAL: Array[float] = [1.0, 0.92, 0.84]
const MANY := 2600000.0      # points of a window from which there are more steps (1920 x 1200 has 2.3 million)
const PLENTY := 1900000.0    # ...down to about so many painted
const LEAST := 0.6           # but never coarser than this
const MODEST: Array[String] = ["intel", "radeon graphics", "radeon(tm) graphics", "radeon vega", "radeon(tm) vega"]   # the small chips, as they name themselves

const SLOWEST := 29.0        # no beat under this: an uneven 24 is still nearer to moving than an even 20
const UNEVEN := 36.0         # from here up the pictures are left as they come: a steady 30 would cost more than the limp does
const SETTLE := 4.0          # seconds the rate must have stayed between before there is a beat
const MISSED := 0.85         # under this share of the beat for SETTLE seconds: it cannot be held
const TRY := 60.0            # seconds to the first look whether there is more to be had, doubled each time there is not...
const TRY_MOST := 960.0

static var at := 0.0         # the beat, pictures a second (0: none, they come as they can)
static var _gap := 0.0
static var _t := 0.0
static var _held := 0.0
static var _try := TRY
static var _free_for := 0.0  # seconds without a beat since the last one

## The sizes the land may be painted at in a window of so many points, finest first.
static func steps(points: float) -> Array[float]:
	var out := USUAL.duplicate()
	if points > MANY:
		var end := maxf(LEAST, sqrt(PLENTY / points))
		if end < USUAL[-1] - 0.12:
			out.append((USUAL[-1] + end) * 0.5)
		out.append(end)
	return out

## At which of them to begin.
static func first(points: float, chip: String) -> int:
	return steps(points).size() - 1 if points > MANY and modest(chip) else 0

## Is this one of the small graphics chips inside a processor? (Only those that say so: of any other it is found out by measuring.)
static func modest(chip: String) -> bool:
	var c := chip.to_lower()
	if c.contains("arc") or c.contains(" rx "):
		return false
	for m in MODEST:
		if c.contains(m):
			return true
	return false

## One picture took `real` seconds on a screen that shows `hz`. `spent`: there is nothing left to be taken away from the picture.
static func judge(real: float, hz: float, spent: bool) -> void:
	if real <= 0.0 or real > 0.25 or hz < 50.0:
		_t = 0.0
		return
	_gap = real if _gap <= 0.0 else lerpf(_gap, real, 1.0 - exp(-real * 1.5))
	var rate := 1.0 / _gap
	if at > 0.0:
		_held += real
		_t = _t + real if rate < at * MISSED else 0.0
		if _t > SETTLE or _held > _try:
			_try = minf(_try * 2.0, TRY_MOST)
			let_go()
		return
	_free_for += real
	if _free_for > 90.0:   # it has gone well without for long
		_try = TRY
	var n := ceilf(hz / rate - 0.03)
	var beat := hz / n
	_t = _t + real if spent and rate < UNEVEN and beat >= SLOWEST and rate > beat * 1.01 and n > 1.0 else 0.0
	if _t > SETTLE:
		_t = 0.0
		_held = 0.0
		at = beat
		Engine.max_fps = roundi(beat) + 1   # one more than the screen takes: at the same number the two can stay out of step for minutes

## No beat any more.
static func let_go() -> void:
	if at > 0.0:
		Engine.max_fps = ProjectSettings.get_setting("application/run/max_fps", 0)
	at = 0.0
	_t = 0.0
	_gap = 0.0
	_free_for = 0.0
