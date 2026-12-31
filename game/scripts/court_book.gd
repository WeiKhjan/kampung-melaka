class_name CourtBook
## What Court notes about those who bow and those who come to be received. In a file of its own because Outing builds on Court
## (later.gd, rule 3).

## One person paying their respect.
class Bow:
	var u: Agents.Unit
	var rite := ""
	var phase := 0             # 0 has seen him and turned to him, 1 down, 2 rising, 3 looking after him
	var t := 0.0               # seconds in this phase
	var d := 0.0               # how far down (0..1)
	var awe := 0.0             # a child's wide eyes
	var emptied := false       # what was in the hands has been put down
	var said := false

## One of those who come before the seat.
class Guest:
	var u: Agents.Unit
	var spot := Vector2.ZERO
	var rite := ""
	var phase := 0             # 0 called, 1 on the way, 2 waiting, 3 bowing, 4 has bowed
	var t := 0.0
	var d := 0.0
