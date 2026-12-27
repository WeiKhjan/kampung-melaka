class_name Piala
extends RefCounted
## What the player has won in the short runs (Cabaran): the medal and the best time of each challenge, and with them
## the trophies that may stand in their own kampung. Kept apart from every kampung (so that "start over" does not
## lose it) and also carried inside the kampung's save, so that it goes with it to another device (merge()).
##
## A trophy is a decoration of the group "trophy" (data.gd). The challenge that names it opens it: its first look
## with a bronze medal, the second with silver, the third with gold. Cabaran.GRAND belongs to all five together.

const PATH := "user://piala.json"

static var medals := {}     ## challenge -> 1 bronze, 2 silver, 3 gold
static var best := {}       ## challenge -> seconds of the fastest win
static var runs := 0        ## runs played to the end, won or lost

static func load_all() -> void:
	medals = {}
	best = {}
	runs = 0
	if FileAccess.file_exists(PATH):
		merge(JSON.parse_string(FileAccess.get_file_as_string(PATH)))

static func save_all() -> void:
	var f := FileAccess.open(PATH, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(to_save()))
		f.close()

static func to_save() -> Dictionary:
	return {"medals": medals, "best": best, "runs": runs}

## Takes in what another record holds: the better medal and the faster time of each.
static func merge(d) -> void:
	if typeof(d) != TYPE_DICTIONARY:
		return
	var was := JSON.stringify(to_save())
	if typeof(d.get("medals")) == TYPE_DICTIONARY:
		for c: String in d["medals"]:
			if Cabaran.ALL.has(c):
				medals[c] = clampi(maxi(int(medals.get(c, 0)), int(d["medals"][c])), 0, 3)
	if typeof(d.get("best")) == TYPE_DICTIONARY:
		for c: String in d["best"]:
			if Cabaran.ALL.has(c) and float(d["best"][c]) > 0.0:
				best[c] = minf(float(best.get(c, INF)), float(d["best"][c]))
	runs = maxi(runs, int(d.get("runs", 0)))
	if JSON.stringify(to_save()) != was:   # (a run reads the file, not the kampung: what came with a kampung goes into it)
		save_all()

## A run has ended. Returns what is new: {"medal": a better one than before, "best": a faster time,
## "trophy": the decoration it opened or gave a new look ("" none), "grand": the same for the trophy of all five,
## "first", "grand_first": that one could not be built at all before}.
static func record(which: String, medal: int, secs: float) -> Dictionary:
	var before := medal_of(which)
	var grand := looks(Cabaran.GRAND)
	runs += 1
	var out := {"medal": medal > before, "best": false, "trophy": "", "grand": false, "first": before == 0, "grand_first": grand == 0}
	if medal > 0:
		out["best"] = not best.has(which) or secs < float(best[which])
		if out["best"]:
			best[which] = snappedf(secs, 0.1)
		if medal > before:
			medals[which] = medal
			out["trophy"] = str(Cabaran.ALL[which]["trophy"])
			out["grand"] = looks(Cabaran.GRAND) > grand
	save_all()
	return out

static func medal_of(which: String) -> int:
	return int(medals.get(which, 0))

static func is_trophy(id: String) -> bool:
	return D.B.has(id) and str(D.B[id].get("grp", "")) == "trophy"

## The challenge a trophy is won in ("" for the one that belongs to all of them).
static func won_in(id: String) -> String:
	for c: String in Cabaran.ORDER:
		if str(Cabaran.ALL[c]["trophy"]) == id:
			return c
	return ""

## How many looks of a trophy are open (0: it is still to be won).
static func looks(id: String) -> int:
	var c := won_in(id)
	if c != "":
		return medal_of(c)
	var least := 3
	for k: String in Cabaran.ORDER:
		least = mini(least, medal_of(k))
	return least

## Why a trophy cannot be put up ("" when it can).
static func locked(id: String) -> String:
	if looks(id) > 0:
		return ""
	var c := won_in(id)
	return L.t("trophy_all") if c == "" else L.t("trophy_win", [Cabaran.title(c)])
