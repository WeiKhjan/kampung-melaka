class_name HowLong
extends RefCounted
## How much longer does the first start take? (Warm.once works, Loading shows it.) Worked out from nothing but what has been done on
## this device and how long that took: so much time for so much work, and as much again for what is left; never beyond the moment at
## which Warm stops anyway; and what comes after it, the first picture of the whole land, belongs to it. A piece of work is not
## like another: see weight().
##
## What is said never goes up, and it does not jump: when things turn out to go faster than thought, the number runs down a little
## quicker until it is right again. Before there is anything to go by nothing is said (-1), and at the end "almost ready" (0)
## and no number that stands still. Times are handed in, so that a check can play a phone, a fast computer and a slow one.

const BASIS := 0.07       # after so much of the work something can be said...
const SOONEST := 2.5      # ...and after so many seconds
const SPARE := 1.08       # a little more than worked out: better early than late
const QUICKEST := 2.5     # so many seconds of the number may go by in one second
const AFTER := 0.035      # what comes after: the land as it stands, as a part of all the work...
const LAND := 0.5         # ...and so much of the work on what stands there, if the time was up before it was done: it is done then
const SOON := 4.0         # below this it is "almost ready"

var all := 0.0            # the work altogether
var done := 0.0
var most := 0.0           # so many seconds at the most, for the work
var land := 0.0           # the work with which everything that stands on the land is done
var left := -1.0          # what is shown, before it is made round
var _last := 0.0
var _share := 0.0

func _init(work: float, most_: float, land_ := 0.0) -> void:
	all = work
	most = most_
	land = land_

## What a kind of material costs the driver, one that is quickly done being 1. (Measured with a software driver. Others differ, but what
## is large for one is large for all: these are the texts of most lines.)
static func weight(id: String) -> float:
	if id in ["diorama_both", "diorama_hang", "diorama_grave"]:
		return 10.0
	if id.begins_with("diorama") and not "leaf" in id:
		return 7.0
	if id.begins_with("diorama") or id.begins_with("crown") or id in ["ground", "water", "flag_cloth"]:
		return 2.0
	return 1.0

## So much more is done, `now` seconds after it all began.
func did(work: float, now: float) -> void:
	done += work
	look(now)

func look(now: float) -> void:
	var gone := now - _last
	_last = now
	if done <= 0.0:
		return
	var pace := now / done
	var more := minf(pace * (all - done), maxf(0.0, most - now))   # seconds
	var to := more + pace * all * AFTER + pace * maxf(0.0, land - done - more / pace) * LAND
	_share = maxf(_share, clampf(now / maxf(0.001, now + to), 0.0, 1.0))
	if left < 0.0:
		if done >= all * BASIS and now >= SOONEST:
			left = to * SPARE
		return
	left = minf(left, maxf(to, left - gone * QUICKEST))

## How much of the wait is over, 0..1, for the bar: it never goes back.
func share() -> float:
	return _share

## Seconds as they are said: in tens, below a minute in fives. 0: almost ready. -1: nothing can be said yet.
func said() -> int:
	if left < 0.0:
		return -1
	if left < SOON:
		return 0
	return ceili(left / 10.0) * 10 if left > 60.0 else ceili(left / 5.0) * 5
