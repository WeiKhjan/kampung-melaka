class_name Eyes
## Somebody in the kampung looks at it out of their own eyes (EyeWalk): what everybody else has to know of that. Whoever works out
## what is in the picture asks sees() and size() while `on`; otherwise nothing of this costs anything. It names no script of the
## game, so that all of them may ask here (Later).

static var on := false               # the picture is the one out of somebody's eyes, now
static var who: Object               # whose (Agents.Unit)
static var at := Vector3.ZERO        # where the eyes are...
static var way := Vector3.FORWARD    # ...and where they look
static var right := Vector3.RIGHT
static var up := Vector3.UP
static var tx := 1.0                 # half the width of the picture, one tile away
static var ty := 0.6                 # half its height
static var was := 0.0                # the angle the usual view has (CamRig.spin), kept meanwhile

## As far as anything is drawn: the haze has taken it before.
static func reach() -> float:
	return 30.0 if Prefs.low else 50.0

## So far there are shadows. Farther, and the near ones would have steps along their edges: one picture of the shadows has to do for
## all of it, and on a phone it is half as fine.
static func shade() -> float:
	return 10.0 if Prefs.low else (12.0 if OS.has_feature("mobile") else 15.0)

## Is a ball of this size in the picture, or nearly? (`more`: a margin to every side, in tangents)
static func sees(p: Vector3, r: float, more := 0.0) -> bool:
	var d := p - at
	var deep := d.dot(way)
	if deep < -r or deep > 60.0 + r:
		return false
	return absf(d.dot(right)) < deep * (tx + more) + r * 1.9 and absf(d.dot(up)) < deep * (ty + more) + r * 1.9

## How many of the picture's own halves (up and down) something one tile tall fills there.
static func size(p: Vector3) -> float:
	return 1.0 / (maxf(0.1, (p - at).dot(way)) * ty)
