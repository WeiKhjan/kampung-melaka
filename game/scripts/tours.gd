class_name Tours
extends Node3D
## Visitors. A boat brings a few of them at a time to the places that have a route (ROUTES); they walk it from stop to
## stop, do what one does there (swim, dive with goggles, pick tea, look up at an old temple ...) and are rowed away
## again. They are nobody's villagers: they eat nothing, work nowhere, and are not saved. Rain, night, a raid or high
## water sends them back to their boat.
##
## A route is data, in the measure the places are written in (a land of 48 tiles: see Terrain.K); only "off" and
## "leap" are steps in tiles of the land as it is. gate: where they land; boat: where their boat lies [x, z, heading]; most: parties at a time;
## stops, in the order one walks them. A stop has "at" (where the party stands, on land that can be walked to from the
## gate), "secs", and "acts": what its members do, handed out in turn. An act:
##   anim     what they do, or anims: [[anim, seconds], ...] in turn
##   off      where they stand, from "at" (without it: in a ring round it)
##   face     the point they look at
##   to       a point in the water to go out to;  lap: points to keep moving between (ring: true = round and round)
##   y        how high they are carried there, from the water's surface (-0.36 to the neck, -0.2 to the waist,
##            -0.03 swimming)
##   boat     true: in a sampan, poling (or "tour_sail": under sail);  row: the animation while it moves, if not
##            poling;  pace: speed while moving;  seat, items: as Chars.set_seat / set_item
##   climb    true: the lap is on ground nobody else walks (the tea terraces), gone up to in a straight line
##   leap     [dx, dz]: now and then a jump from where they stand (a raft) into the water, and back up
##   kid      true: for a child, when the party has one
## Stops that cannot be used on the land as it is (see _usable) are left out, and tools/test_tours.gd says which.

const WALK := 0.9            # of D.WALK: they stroll
const GAP := [16.0, 34.0]    # seconds between two parties
const BOAT_Y := Terrain.BOAT_Y - Terrain.WATER_Y

const ROUTES := {
	"redang": {
		"gate": [40.8, 27.6], "boat": [43.7, 27.9, 1.2], "most": 6, "size": [2, 4], "takes": [4, 7],
		"stops": [
			{"id": "sail", "at": [8.4, 14.0], "secs": 50, "acts": [
				{"boat": "tour_sail", "row": "sail", "lap": [[5.4, 14.2], [1.5, 11.6], [1.2, 6.0], [3.6, 2.0], [12.0, 1.0], [30.0, 0.9], [42.0, 1.3], [45.6, 3.2]], "pace": 1.3},
				{"anim": "goggle_dive", "lap": [[5.3, 12.4], [5.0, 15.6]], "y": -0.035, "pace": 0.1},
				{"anims": [["wave", 3], ["point", 3], ["watch", 4]], "off": [-0.8, 0.4], "face": [1.0, 10.0]},
				{"anim": "splash", "to": [6.0, 15.2], "y": -0.2, "face": [5.0, 15.2], "kid": true}]},
			{"id": "rocks", "at": [39.8, 11.2], "secs": 24, "acts": [
				{"anim": "fish", "items": {"r": "rod_cast"}, "off": [1.5, -0.3], "face": [48.0, 10.0]},
				{"anim": "net_cast", "to": [43.4, 9.8], "y": -0.15, "face": [48.0, 9.0]},
				{"anims": [["point", 4], ["watch", 5]], "off": [0.9, 0.7], "face": [48.0, 11.0]},
				{"boat": true, "anim": "fish", "items": {"r": "rod_cast"}, "to": [45.3, 8.2], "face": [48.0, 6.0]}]},
			{"id": "reef", "at": [40.4, 15.2], "secs": 30, "acts": [
				{"anim": "goggle_dive", "lap": [[44.6, 13.8], [45.7, 16.8]], "y": -0.035, "pace": 0.12},
				{"anim": "goggle_dive", "lap": [[45.6, 14.2], [44.5, 17.4]], "y": -0.035, "pace": 0.1},
				{"anim": "tread", "to": [44.3, 15.6], "y": -0.36, "face": [45.4, 15.4]}]},
			{"id": "games", "at": [39.4, 18.6], "secs": 24, "acts": [
				{"anim": "sepak", "off": [-0.5, 0.0], "face": [39.9, 18.6]},
				{"anim": "sepak_b", "off": [0.5, 0.0], "face": [38.9, 18.6]},
				{"anim": "kite", "off": [0.9, 1.5], "face": [47.0, 19.0]},
				{"anims": [["cheer", 3], ["clap", 4]], "off": [0.0, -1.0], "face": [39.4, 18.6], "kid": true}]},
			{"id": "swim", "at": [40.6, 22.8], "secs": 30, "acts": [
				{"anim": "swim", "lap": [[44.2, 21.0], [44.7, 25.0]], "y": -0.03, "pace": 0.42},
				{"anim": "float_back", "to": [46.2, 22.8], "y": -0.06},
				{"anim": "splash", "to": [43.7, 23.0], "y": -0.22, "face": [43.7, 24.0], "kid": true},
				{"anim": "splash", "to": [43.7, 23.8], "y": -0.22, "face": [43.7, 22.8]},
				{"anim": "swim", "lap": [[45.5, 24.6], [45.2, 20.6]], "y": -0.03, "pace": 0.36}]},
			{"id": "turtles", "at": [39.9, 25.6], "secs": 18, "acts": [
				{"anim": "squat", "seat": "squat", "off": [0.2, -0.3], "face": [40.5, 25.0]},
				{"anims": [["point", 4], ["talk", 4]], "off": [-0.4, 0.0], "face": [40.5, 25.0]},
				{"anim": "watch", "off": [0.0, 0.5], "face": [40.5, 25.0]}]},
			{"id": "raft", "at": [40.1, 30.2], "secs": 34, "acts": [
				{"anims": [["wave", 3], ["cheer", 2]], "to": [45.2, 30.2], "y": 0.085, "leap": [0.0, -1.1]},
				{"anim": "swim", "lap": [[44.0, 29.0], [46.5, 29.2], [46.5, 31.6], [44.0, 31.7]], "ring": true, "y": -0.03, "pace": 0.4},
				{"anims": [["wave", 3], ["look_up", 4]], "to": [45.5, 30.7], "y": 0.085, "leap": [0.9, 0.8]},
				{"anim": "tread", "to": [44.2, 30.5], "y": -0.36, "face": [45.2, 30.4]}]},
			{"id": "skerry", "at": [40.3, 34.0], "secs": 32, "acts": [
				{"anims": [["wave", 3], ["cheer", 2]], "to": [45.0, 34.0], "y": 0.3, "leap": [0.95, 0.45]},
				{"anim": "swim", "lap": [[43.8, 33.0], [46.1, 33.1], [46.2, 35.1], [43.8, 35.0]], "ring": true, "y": -0.03, "pace": 0.38},
				{"anim": "tread", "to": [44.0, 34.3], "y": -0.36, "face": [45.0, 34.0]}]},
			{"id": "boats", "at": [40.6, 37.0], "secs": 40, "acts": [
				{"boat": true, "lap": [[44.0, 37.2], [47.2, 33.0], [47.4, 17.0], [46.9, 9.6], [47.5, 21.0], [47.2, 36.0]], "ring": true, "pace": 0.75},
				{"boat": true, "lap": [[44.2, 37.8], [46.2, 38.9], [47.4, 34.0], [47.3, 27.0]], "pace": 0.6}]},
			{"id": "sands", "at": [34.0, 39.4], "secs": 30, "acts": [
				{"anim": "sunbathe", "off": [-0.9, 0.2], "face": [34.0, 48.0]},
				{"anim": "sandcastle", "off": [0.3, 0.6], "face": [34.6, 40.6], "kid": true},
				{"anim": "shell_pick", "lap": [[31.2, 40.7], [36.8, 40.5]], "pace": 0.2},
				{"anim": "sunbathe", "off": [-1.6, 0.3], "face": [33.0, 48.0]},
				{"anim": "float_back", "to": [35.2, 42.9], "y": -0.06},
				{"anim": "net_cast", "to": [32.6, 42.3], "y": -0.15, "face": [32.0, 48.0]}]},
			{"id": "race", "at": [8.6, 24.0], "secs": 40, "acts": [
				{"boat": true, "row": "paddle_r", "lap": [[4.4, 24.6], [2.9, 17.0], [2.6, 24.0], [2.9, 31.0]], "ring": true, "pace": 1.15},
				{"boat": true, "row": "paddle_l", "lap": [[4.4, 25.4], [1.9, 17.4], [1.6, 24.4], [1.9, 31.4]], "ring": true, "pace": 1.05},
				{"anims": [["cheer", 3], ["clap", 3], ["point", 3]], "off": [-0.9, -0.5], "face": [2.0, 24.0]},
				{"anim": "splash", "to": [6.2, 25.3], "y": -0.2, "face": [5.2, 25.3], "kid": true}]},
			{"id": "shade", "at": [33.6, 23.6], "secs": 22, "acts": [
				{"anim": "congkak", "seat": "floor", "off": [0.0, -0.19], "face": [33.6, 24.0]},
				{"anim": "congkak_b", "seat": "floor", "off": [0.0, 0.19], "face": [33.6, 23.0]},
				{"anim": "doze", "seat": "floor", "off": [0.8, 0.3]},
				{"anim": "drink", "seat": "floor", "off": [-0.7, 0.2], "face": [33.6, 23.6]}]},
		],
	},
	"cameron": {
		"gate": [14.0, 40.9], "boat": [14.6, 42.9, 0.3], "most": 3, "size": [2, 4], "takes": [3, 5],
		"stops": [
			{"id": "tea_west", "at": [10.2, 19.0], "secs": 26, "acts": [
				{"anim": "tea_pick", "climb": true, "lap": [[7.6, 17.6], [7.4, 18.6]], "pace": 0.05},
				{"anim": "tea_pick", "climb": true, "lap": [[6.4, 19.4], [6.6, 20.4]], "pace": 0.05},
				{"anim": "tea_pick", "climb": true, "lap": [[7.8, 20.8], [7.9, 21.8]], "pace": 0.05},
				{"anims": [["point", 4], ["look_up", 4]], "off": [-0.4, 0.3], "face": [3.0, 19.0]}]},
			{"id": "tea_north", "at": [18.0, 8.6], "secs": 24, "acts": [
				{"anim": "tea_pick", "climb": true, "lap": [[13.6, 6.4], [12.6, 6.5]], "pace": 0.05},
				{"anim": "tea_pick", "climb": true, "lap": [[21.4, 6.2], [22.4, 6.1]], "pace": 0.05},
				{"anims": [["look_up", 5], ["talk", 4]], "off": [0.0, 0.4], "face": [18.0, 3.0]}]},
			{"id": "knoll", "at": [24.6, 29.6], "secs": 18, "acts": [
				{"anims": [["point", 4], ["talk", 4]], "off": [-0.5, 0.0], "face": [20.0, 4.0]},
				{"anim": "look_up", "off": [0.4, 0.2], "face": [10.0, 10.0]},
				{"anim": "listen", "off": [0.0, 0.7], "face": [20.0, 4.0]}]},
			{"id": "stream", "at": [30.0, 22.0], "secs": 22, "acts": [
				{"anim": "splash", "to": [31.5, 21.8], "y": -0.12, "face": [31.7, 23.0], "kid": true},
				{"anim": "shell_pick", "off": [0.4, 0.8]},
				{"anim": "sit_floor", "seat": "floor", "off": [0.2, -0.7], "face": [33.0, 22.0]}]},
			{"id": "picnic", "at": [18.0, 33.3], "secs": 24, "acts": [
				{"anim": "eat", "seat": "floor", "off": [-0.4, 0.0], "face": [18.4, 33.3]},
				{"anim": "drink", "seat": "floor", "off": [0.4, 0.0], "face": [17.6, 33.3]},
				{"anim": "doze", "seat": "floor", "off": [0.0, 0.7]}]},
			{"id": "forest", "at": [40.3, 20.0], "secs": 18, "acts": [
				{"anim": "look_up", "off": [0.3, -0.5], "face": [46.0, 19.0]},
				{"anims": [["point", 4], ["listen", 5]], "off": [0.0, 0.4], "face": [46.0, 21.0]}]},
		],
	},
	"chini": {
		"gate": [8.0, 40.8], "boat": [8.6, 42.9, 0.3], "most": 3, "size": [2, 4], "takes": [3, 5],
		"stops": [
			{"id": "picnic", "at": [12.0, 34.8], "secs": 22, "acts": [
				{"anim": "eat", "seat": "floor", "off": [-0.4, 0.0], "face": [12.4, 34.8]},
				{"anim": "drink", "seat": "floor", "off": [0.4, 0.0], "face": [11.6, 34.8]},
				{"anim": "doze", "seat": "floor", "off": [0.0, 0.7]}]},
			{"id": "swim", "at": [21.4, 28.0], "secs": 26, "acts": [
				{"anim": "swim", "lap": [[24.4, 26.2], [26.4, 24.2]], "y": -0.03, "pace": 0.36},
				{"anim": "float_back", "to": [25.6, 25.6], "y": -0.06},
				{"anim": "splash", "to": [23.3, 26.9], "y": -0.2, "face": [24.4, 26.0], "kid": true}]},
			{"id": "lotus", "at": [23.4, 18.4], "secs": 20, "acts": [
				{"anims": [["point", 4], ["talk", 4]], "off": [0.3, -0.5], "face": [31.0, 19.6]},
				{"anim": "watch", "off": [0.3, 0.4], "face": [31.0, 19.6]},
				{"anim": "sit_floor", "seat": "floor", "off": [-0.3, 1.1], "face": [31.0, 19.6]}]},
			{"id": "boats", "at": [23.2, 20.6], "secs": 44, "acts": [
				{"boat": true, "lap": [[26.4, 19.8], [28.0, 16.6], [31.5, 15.2], [35.2, 17.4], [35.4, 21.2], [32.0, 22.4], [28.2, 21.6]], "ring": true, "pace": 0.6},
				{"boat": true, "lap": [[26.6, 20.6], [29.0, 21.4], [33.0, 21.6], [35.0, 19.6]], "pace": 0.5}]},
			{"id": "naga", "at": [31.0, 12.0], "secs": 20, "acts": [
				{"anims": [["talk", 5], ["point", 4]], "off": [-0.5, 0.0], "face": [31.4, 18.6]},
				{"anim": "listen", "off": [0.3, -0.3], "face": [30.5, 12.0]},
				{"anim": "look_up", "off": [0.5, 0.5], "face": [31.4, 18.6]}]},
			{"id": "angle", "at": [42.8, 25.8], "secs": 24, "acts": [
				{"anim": "fish", "items": {"r": "rod_cast"}, "off": [-0.6, -0.7], "face": [37.0, 25.0]},
				{"anim": "fish", "items": {"r": "rod_cast"}, "off": [-0.6, 0.7], "face": [37.0, 26.6]},
				{"anim": "squat", "seat": "squat", "off": [0.2, 0.0], "face": [37.0, 25.8]}]},
		],
	},
	"bujang": {
		"gate": [18.0, 40.9], "boat": [18.6, 42.9, 0.3], "most": 3, "size": [2, 4], "takes": [3, 5],
		"stops": [
			{"id": "candi_south", "at": [9.5, 33.2], "secs": 18, "acts": [
				{"anim": "watch", "off": [-0.5, 0.0], "face": [9.5, 30.5]},
				{"anims": [["point", 4], ["talk", 4]], "off": [0.5, 0.0], "face": [9.5, 30.5]},
				{"anim": "listen", "off": [0.0, 0.6], "face": [9.5, 30.5]}]},
			{"id": "river", "at": [28.2, 24.0], "secs": 24, "acts": [
				{"anim": "fish", "items": {"r": "rod_cast"}, "off": [0.6, -0.7], "face": [34.0, 23.0]},
				{"anim": "net_cast", "to": [29.85, 24.7], "y": -0.13, "face": [34.0, 25.0]},
				{"anim": "squat", "seat": "squat", "off": [0.0, 0.4], "face": [34.0, 24.0]}]},
			{"id": "candi_great", "at": [16.0, 18.2], "secs": 24, "acts": [
				{"anim": "look_up", "off": [-0.7, 0.0], "face": [16.0, 14.0]},
				{"anims": [["point", 4], ["talk", 5]], "off": [0.0, 0.3], "face": [16.0, 14.0]},
				{"anim": "listen", "off": [0.7, 0.1], "face": [15.6, 18.4]},
				{"anim": "watch", "off": [1.3, -0.2], "face": [16.0, 14.0], "kid": true}]},
			{"id": "jerai", "at": [18.4, 11.6], "secs": 16, "acts": [
				{"anim": "look_up", "off": [-0.4, 0.0], "face": [3.0, 2.0]},
				{"anims": [["point", 4], ["look_up", 4]], "off": [0.4, 0.3], "face": [3.0, 2.0]}]},
			{"id": "candi_north", "at": [27.2, 8.5], "secs": 18, "acts": [
				{"anim": "watch", "off": [0.0, -0.5], "face": [24.5, 8.5]},
				{"anims": [["talk", 4], ["point", 4]], "off": [0.2, 0.5], "face": [24.5, 8.5]}]},
			{"id": "padi", "at": [26.6, 13.4], "secs": 18, "acts": [
				{"anims": [["check_padi", 3.4], ["look_up", 3]], "off": [-0.5, -0.4], "face": [26.5, 11.0]},
				{"anims": [["point", 4], ["talk", 4]], "off": [0.5, 0.0], "face": [26.5, 11.0]}]},
		],
	},
	"niah": {
		"gate": [20.0, 40.9], "boat": [20.6, 42.9, 0.3], "most": 3, "size": [2, 4], "takes": [3, 5],
		"stops": [
			{"id": "angle", "at": [12.0, 26.0], "secs": 22, "acts": [
				{"anim": "fish", "items": {"r": "rod_cast"}, "off": [-0.4, -0.7], "face": [6.0, 25.0]},
				{"anim": "squat", "seat": "squat", "off": [0.2, 0.3], "face": [6.0, 26.0]}]},
			{"id": "pond", "at": [38.5, 17.6], "secs": 22, "acts": [
				{"anim": "eat", "seat": "floor", "off": [-0.4, 0.0], "face": [38.9, 17.6]},
				{"anim": "drink", "seat": "floor", "off": [0.4, 0.0], "face": [38.1, 17.6]},
				{"anim": "doze", "seat": "floor", "off": [0.0, 0.7]}]},
			{"id": "mouth", "at": [25.0, 9.9], "secs": 20, "acts": [
				{"anim": "look_up", "off": [-0.6, 0.0], "face": [25.0, 4.0]},
				{"anims": [["point", 4], ["talk", 4]], "off": [0.2, 0.3], "face": [25.0, 4.0]},
				{"anim": "listen", "off": [0.8, 0.0], "face": [25.0, 4.0]}]},
			{"id": "cave", "at": [25.0, 6.2], "secs": 24, "acts": [
				{"anim": "lamp_up", "off": [-0.5, -0.4], "face": [24.0, 3.0]},
				{"anim": "look_up", "off": [0.4, -0.2], "face": [26.0, 3.0]},
				{"anims": [["point", 4], ["listen", 4]], "off": [0.0, 0.5], "face": [25.0, 3.0]}]},
			{"id": "spring", "at": [12.6, 10.8], "secs": 18, "acts": [
				{"anim": "squat", "seat": "squat", "off": [-0.4, -0.2], "face": [10.3, 8.7]},
				{"anims": [["point", 4], ["watch", 4]], "off": [0.2, 0.3], "face": [10.3, 8.7]}]},
		],
	},
	"kinabatangan": {
		"gate": [17.8, 21.0], "boat": [15.5, 21.6, 1.5], "most": 3, "size": [2, 3], "takes": [3, 4],
		"stops": [
			{"id": "cruise", "at": [17.6, 23.6], "secs": 46, "acts": [
				{"boat": true, "lap": [[15.0, 23.4], [14.7, 26.4], [15.5, 30.0], [15.5, 33.4], [15.0, 36.6]], "pace": 0.7},
				{"boat": true, "lap": [[15.3, 20.6], [15.2, 18.4], [16.8, 15.4], [19.8, 12.0], [22.9, 9.2], [22.4, 5.0]], "pace": 0.7}]},
			{"id": "creek", "at": [24.6, 28.0], "secs": 20, "acts": [
				{"anim": "splash", "to": [24.6, 29.9], "y": -0.14, "face": [25.6, 30.0], "kid": true},
				{"anim": "watch", "off": [0.5, 0.0], "face": [24.6, 31.0]},
				{"anim": "squat", "seat": "squat", "off": [-0.5, 0.2], "face": [24.6, 31.0]}]},
			{"id": "shade", "at": [26.4, 25.6], "secs": 22, "acts": [
				{"anim": "eat", "seat": "floor", "off": [-0.4, 0.0], "face": [26.8, 25.6]},
				{"anim": "drink", "seat": "floor", "off": [0.4, 0.0], "face": [26.0, 25.6]},
				{"anim": "doze", "seat": "floor", "off": [0.0, 0.7]}]},
			{"id": "angle", "at": [31.0, 21.0], "secs": 24, "acts": [
				{"anim": "fish", "items": {"r": "rod_cast"}, "off": [0.3, -0.5], "face": [36.0, 20.0]},
				{"anim": "net_cast", "to": [33.1, 21.3], "y": -0.13, "face": [36.0, 22.0]}]},
			{"id": "birds", "at": [23.6, 13.2], "secs": 18, "acts": [
				{"anim": "look_up", "off": [-0.5, 0.0], "face": [23.0, 5.0]},
				{"anims": [["point", 4], ["listen", 4]], "off": [0.4, 0.2], "face": [23.0, 5.0]}]},
		],
	},
}

enum { WALK_TO, IN, DO, OUT, READY, HOME }

class Guest:
	var u: Agents.Unit
	var kid := false
	var mode := READY
	var act: Dictionary = {}
	var spot := Vector2.ZERO      # where they stand at this stop
	var wet := false              # carried by the water (or a boat) and not by the ground
	var wy := 0.0                 # how high, from the water's surface
	var k := 0                    # which point of the lap they are making for
	var dir := 1
	var t := 0.0                  # seconds in this mode
	var seq := 0                  # which of "anims"
	var seq_t := 0.0
	var back := -1                # on the way home from a lap: the point of it they are making for (-1: straight to the shore)
	var leap := -1.0              # seconds into a jump off the raft (-1: none)
	var leap_from := Vector2.ZERO
	var dressed := false
	var stop := ""                # the stop they are at, and what they were last seen doing there (for the check)
	var note := ""

class Party:
	var guests: Array[Guest] = []
	var plan: Array[int] = []     # the stops they mean to see
	var at := -1                  # index into plan (-1 on the way in; plan.size() on the way out)
	var t := 0.0                  # seconds at this stop since the first of them began
	var going := true

var g: Game
var route: Dictionary = {}
var stops: Array = []             # the usable stops of this place's route
var dropped: Array[String] = []   # "stop" or "stop/act n": what the land does not allow (for the check)
var parties: Array[Party] = []
var _site := -1
var _land: Terrain = null
var _wait := 8.0
var _serial := 0
var _told := -1                   # the day the player was last told of visitors
# for the check (tools/test_tours.gd)
var force := 0                    # 1: they come whatever the weather; -1: nobody comes
var landed := 0                   # parties that have come ashore
var left := 0                     # ... and gone again
var played := {}                  # "stop/what was done" -> how often
var longest := 0.0                # the longest anybody was on the way to a stop
var _marks: Array = []            # [MeshInstance3D, tile]: the waymark of each stop
var _fittings: Node3D = null
var _reach := {}                  # tiles that can be walked to from the gate

func _init(game: Game) -> void:
	g = game

## True where visitors come at all.
func open() -> bool:
	if force != 0:
		return force > 0
	return not route.is_empty() and g.settled and g.sky.night < 0.25 and not g.sky.raining and g.agents.raid.is_empty() and g.agents.foes.is_empty() and g.haz.level <= 0.0

func tick(dt: float) -> void:
	if _site != Terrain.site_id or _land != g.terrain:
		_setup()
	if route.is_empty() or not g.settled:
		return
	var fair := open()
	_wait -= dt
	var most := int(route["most"])
	if Prefs.low:   # (a slow device draws half as many of them)
		most = (most + 1) / 2
	if fair and _wait <= 0.0 and parties.size() < most and not stops.is_empty():
		_wait = randf_range(GAP[0], GAP[1])
		_arrive()
	for p: Party in parties.duplicate():
		_party(p, dt, fair)
	for m: Array in _marks:
		(m[0] as Node3D).visible = not g.occ.has(m[1])

# ---------- the place ----------

func _setup() -> void:
	clear()
	_site = Terrain.site_id
	_land = g.terrain
	route = ROUTES.get(String(Terrain.site()["id"]), {})
	stops = []
	dropped = []
	_reach = {}
	if _fittings != null:
		_fittings.queue_free()
		_fittings = null
	_marks = []
	if route.is_empty() or _land == null:
		return
	_reach = reach_from(_land, _v(route["gate"]))
	for s: Dictionary in route["stops"]:
		var use := usable(_reach, s, dropped)
		if not use.is_empty():
			stops.append(use)
	_fit_out()
	if "--tour" in OS.get_cmdline_user_args():   # for looking at it: the route is busy from the first moment
		prime()

## A point of a route on this land. Routes are written, like the places themselves, for a land of 48 tiles.
static func _v(a: Array) -> Vector2:
	return Terrain.w2(a[0], a[1])

## A step from such a point: people stand as far apart on a large land as on a small one.
static func _o(a: Array) -> Vector2:
	return Vector2(a[0], a[1])

## Every tile that can be walked to from there.
static func reach_from(land: Terrain, from: Vector2) -> Dictionary:
	var n := Terrain.N
	var reach := {}
	var todo: Array[Vector2i] = [Vector2i(int(from.x), int(from.y))]
	if not land.walkable(todo[0].x, todo[0].y):
		return reach
	reach[todo[0]] = true
	while not todo.is_empty():
		var c: Vector2i = todo.pop_back()
		for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var q := c + d
			if q.x >= 0 and q.y >= 0 and q.x < n and q.y < n and not reach.has(q) and land.walkable(q.x, q.y):
				reach[q] = true
				todo.append(q)
	return reach

static func dry(reach: Dictionary, p: Vector2) -> bool:
	return reach.has(Vector2i(int(floor(p.x)), int(floor(p.y)))) and Terrain.water_dist(p.x, p.y) > 0.15

func _dry(p: Vector2) -> bool:
	return dry(_reach, p)

## The stop as it can be used on this land: with the acts the land allows (what it does not goes into `dropped`).
## Empty if nobody can get there.
static func usable(reach: Dictionary, s: Dictionary, dropped: Array[String]) -> Dictionary:
	var at := _v(s["at"])
	if not dry(reach, at):
		dropped.append(String(s["id"]))
		return {}
	var acts: Array = []
	var k := 0
	for a: Dictionary in s["acts"]:
		var ok := true
		var water: Array = []
		if a.has("to"):
			water.append(a["to"])
		if a.has("lap") and (a.has("y") or a.has("boat")):
			water.append_array(a["lap"])
		if a.get("climb", false):
			for w: Array in a["lap"]:
				ok = ok and Terrain.water_dist(_v(w).x, _v(w).y) > 0.15
		for w: Array in water:
			if a.has("leap") or float(a.get("y", 0.0)) > 0.0:
				continue   # (up on something that floats)
			var y := float(a.get("y", 0.0))   # (standing waist deep wants little water; a boat or a swimmer more)
			ok = ok and Terrain.water_dist(_v(w).x, _v(w).y) < (-0.1 if y > -0.3 and y < -0.1 and not a.has("boat") else -0.45)
		if a.has("lap") and water.is_empty() and not a.get("climb", false):
			for w: Array in a["lap"]:
				ok = ok and dry(reach, _v(w))
		if a.has("off") and not dry(reach, at + _o(a["off"])):
			ok = false
		if ok:
			acts.append(a)
		else:
			dropped.append("%s/act %d" % [s["id"], k])
		k += 1
	if acts.is_empty():
		return {}
	var out := s.duplicate()
	out["acts"] = acts
	return out

## What stands along the route: the visitors' boat at the gate, a waymark at each stop, and what a stop needs.
func _fit_out() -> void:
	_fittings = Node3D.new()
	add_child(_fittings)
	var b := MB.new()
	var bt: Array = route["boat"]
	var moor := _v(bt)
	if Terrain.water_dist(moor.x, moor.y) < -0.3:
		b.at(moor.x, Terrain.WATER_Y - 0.03, moor.y, bt[2], 1.55)
		Props.sampan(b, MB.C("8a4f2e"))
		# an awning of matting amidships, and a pennant
		for sx: float in [-0.13, 0.13]:
			for sz: float in [-0.3, 0.3]:
				b.cyl(0.008, 0.008, 0.26, sx, 0.08, sz, MB.C("6e4f34"), MB.COL, 4)
		b.box(0.34, 0.016, 0.72, 0, 0.34, 0, MB.C("d8c48a"), MB.COL)
		b.box(0.36, 0.01, 0.12, 0, 0.345, 0, MB.C("b8402c"), MB.COL)
		b.cyl(0.006, 0.006, 0.34, 0, 0.35, -0.34, MB.C("6e4f34"), MB.COL, 4)
		b.box(0.004, 0.06, 0.13, 0, 0.62, -0.27, MB.C("d0a52a"), MB.COL)
		b.reset()
	if String(Terrain.site()["id"]) == "redang":
		# the bamboo raft off the east beach: lashed culms, a mooring post
		var cane := MB.C("c2ad6c")
		var raft := _v([45.35, 30.45])
		b.at(raft.x, Terrain.WATER_Y - 0.035, raft.y, 0.25)
		for k in 11:
			b.cyl(0.05, 0.055, 1.7, -0.55 + k * 0.11, 0.06, -0.85, cane.darkened(0.06 * (k % 3)), MB.COL, 6, Vector3(PI * 0.5, 0, 0))
		for sz: float in [-0.62, 0.0, 0.62]:
			b.cyl(0.03, 0.03, 1.26, 0.63, 0.115, sz, cane.darkened(0.2), MB.COL, 5, Vector3(0, 0, PI * 0.5))
		b.cyl(0.018, 0.022, 0.5, 0.72, -0.2, -0.95, MB.C("6e4f34"), MB.COL, 5)
		b.reset()
		# the coral garden the divers go out to, and a line of floats round the water for swimming
		var rng := RandomNumberGenerator.new()
		rng.seed = 4242
		for k in 34:   # (seen through the water: patches of colour lying just under the surface)
			var c := _v([45.1 + rng.randf_range(-1.3, 1.6), 15.6 + rng.randf_range(-2.9, 2.9)])
			if Terrain.water_dist(c.x, c.y) < -0.5:
				for e in 3:   # (three lobes to a head of coral, so that none is a plain disc)
					_reef_patch(c + Vector2.from_angle(k * 1.3 + e * 2.1) * 0.12 * e, (rng.randf_range(0.12, 0.24) if k % 5 < 3 else rng.randf_range(0.34, 0.6)) * (1.0 - 0.22 * e), [MB.C("d9483c"), MB.C("e8862a"), MB.C("b0409a"), MB.C("1f6f74"), MB.C("17606e")][k % 5], 0.5 if k % 5 < 3 else 0.42, k + e * 3)
		var pts: Array[Vector2] = []
		for k in 13:
			var f := k / 12.0
			pts.append(_v([43.5 + 3.2 * sin(f * PI), lerpf(20.0, 26.0, f)]))
		for k in pts.size():
			var c := pts[k]
			if Terrain.water_dist(c.x, c.y) < -0.3:
				b.sph(0.065, c.x, Terrain.WATER_Y + 0.005, c.y, MB.C("c8562e") if k % 2 == 0 else MB.C("e6dcc0"), MB.COL, Vector3(1, 0.8, 1), 7, 4)
	var mi := b.instance()
	_fittings.add_child(mi)
	# a waymark at every stop: a post with a pennant of the route's colour (gone while something is built on its tile)
	for s: Dictionary in stops:
		var at := _v(s["at"]) + Vector2(-0.42, -0.42)
		var w := MB.new()
		w.cyl(0.014, 0.02, 0.46, 0, 0, 0, MB.C("7a5a3a"), MB.COL, 5)
		w.box(0.11, 0.07, 0.006, 0.055, 0.37, 0, MB.C("d0a52a"), MB.COL)
		w.box(0.11, 0.022, 0.007, 0.055, 0.394, 0, MB.C("b8402c"), MB.COL)
		var wm := w.instance()
		wm.position = Vector3(at.x, _land.height(at.x, at.y), at.y)
		wm.rotation.y = 0.6
		_fittings.add_child(wm)
		_marks.append([wm, Vector2i(int(at.x), int(at.y))])

func _reef_patch(at: Vector2, r: float, col: Color, alpha: float, k: int) -> void:
	var m := CylinderMesh.new()
	m.top_radius = r
	m.bottom_radius = r
	m.height = 0.002
	m.radial_segments = 7
	m.rings = 0
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = Color(col.r, col.g, col.b, alpha)
	m.material = mat
	var mi := MeshInstance3D.new()
	mi.mesh = m
	mat.render_priority = 1
	mi.position = Vector3(at.x, Terrain.WATER_Y + 0.022 + 0.0004 * (k % 5), at.y)
	mi.rotation.y = k * 0.7
	mi.scale = Vector3(1.0, 1.0, 0.62 + 0.3 * fposmod(k * 0.37, 1.0))
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_fittings.add_child(mi)

## Nobody is left: a new place, a game loaded, the kampung given up.
func clear() -> void:
	for p: Party in parties:
		for m: Guest in p.guests:
			if is_instance_valid(m.u.node):
				m.u.node.queue_free()
	parties.clear()
	_wait = 8.0

# ---------- people ----------

func _guest(at: Vector2, kid: bool) -> Guest:
	_serial += 1
	var comm: String = ["cina", "india", "melayu", "cina", "kadazan", "india", "iban"][_serial % 7]
	var fem := _serial % 2 == 0
	var kind: String = D.COMM_INFO[comm]["f" if fem or comm == "melayu" else "m"]   # (the farmer's broad hat is no hat to swim in)
	var u := Agents.Unit.new()
	u.kind = kind
	u.role = "visitor"
	u.comm = comm
	u.fem = fem or comm == "melayu"
	u.variant = _serial % 3
	u.at = randf() * 10.0
	u.director = self
	u.pos = at
	u.speed = D.WALK * WALK
	u.serial = 100000 + _serial
	u.gait = 0.94 + 0.12 * fposmod(_serial * 0.618, 1.0)
	u.node = Chars.make(kind, u.variant, 0 if kid else 1)
	add_child(u.node)
	g.agents._place(u)
	var m := Guest.new()
	m.u = u
	m.kid = kid
	return m

func _plan() -> Array[int]:
	var busy := {}
	for p: Party in parties:
		for k in range(maxi(p.at, 0), p.plan.size()):
			busy[p.plan[k]] = int(busy.get(p.plan[k], 0)) + (3 if k == p.at else 1)
	var order: Array = []
	for k in stops.size():
		var at := _v(stops[k]["at"])
		if not g.occ.has(Vector2i(int(at.x), int(at.y))):
			order.append(k)
	order.shuffle()
	order.sort_custom(func(a: int, b: int) -> bool: return int(busy.get(a, 0)) < int(busy.get(b, 0)))   # where nobody is, first
	var takes: Array = route["takes"]
	var n := mini(order.size(), randi_range(takes[0], takes[1]))
	var plan: Array[int] = []
	for k in n:
		plan.append(order[k])
	plan.sort()   # in the order of the route
	if randf() < 0.5:
		plan.reverse()
	return plan

func _arrive() -> Party:
	if _told != g.day:
		_told = g.day
		g.toast.emit(L.t("tour_land"), 0)
	var p := Party.new()
	var size: Array = route["size"]
	var n := randi_range(size[0], size[1])
	var gate := g.agents.clear_spot(_v(route["gate"]))   # (beside whatever has been built on the landing)
	for k in n:
		p.guests.append(_guest(gate + Vector2(randf_range(-0.35, 0.35), randf_range(-0.35, 0.35)), k == n - 1 and n > 2 and randf() < 0.75))
	p.plan = _plan()
	parties.append(p)
	landed += 1
	_next(p)
	return p

## A party at every stop, already at it (for pictures and for the check).
func prime() -> void:
	clear()
	for k in stops.size():
		var p := Party.new()
		var s: Dictionary = stops[k]
		var n := mini((s["acts"] as Array).size(), 4)
		for i in n:
			p.guests.append(_guest(_v(s["at"]), i == n - 1 and n > 2))
		p.plan = [k]
		for extra in 2:
			var e := (k + 3 + extra * 2) % stops.size()
			if not p.plan.has(e):
				p.plan.append(e)
		parties.append(p)
		_next(p)
		for m: Guest in p.guests:
			m.u.pos = m.spot
			m.u.path = PackedVector2Array()
			m.u.pi = 0
			if m.act.has("face"):
				var d := _v(m.act["face"]) - m.spot
				m.u.node.rotation.y = atan2(d.x, d.y)
			var first := _first(m)
			if first != m.spot:
				m.u.pos = first
				m.wet = true
				m.mode = DO
				m.k = 1 % maxi(1, (m.act.get("lap", []) as Array).size())
				_dress(m)

## On to the next stop of the plan, or home.
func _next(p: Party) -> void:
	p.at += 1
	p.t = 0.0
	p.going = true
	if p.at >= p.plan.size():
		for m: Guest in p.guests:
			m.mode = HOME
			m.act = {}
			m.t = 0.0
			g.agents.go(m.u, _v(route["gate"]) + Vector2(randf_range(-0.3, 0.3), randf_range(-0.3, 0.3)))
		return
	var s: Dictionary = stops[p.plan[p.at]]
	var acts: Array = s["acts"]
	var at := _v(s["at"])
	var taken := {}
	var rot := randi() % acts.size()
	for i in p.guests.size():
		var m := p.guests[i]
		var pick := -1
		for j in acts.size():   # the child's part to the child, if there is one; then whatever is free
			var c := (j + rot + i) % acts.size()
			if not taken.has(c) and bool((acts[c] as Dictionary).get("kid", false)) == m.kid and pick < 0:
				pick = c
		for j in acts.size():
			var c := (j + rot + i) % acts.size()
			if not taken.has(c) and pick < 0 and (m.kid or not (acts[c] as Dictionary).get("kid", false) or acts.size() <= p.guests.size()):
				pick = c
		if pick >= 0:
			taken[pick] = true
			m.act = acts[pick]
			m.spot = at + (_o(m.act["off"]) if m.act.has("off") else Vector2.from_angle(i * 2.4 + 0.5) * 0.55)
		else:   # more people than parts: the rest look on
			m.act = {"anim": "watch", "face": s["at"]}
			m.spot = at + Vector2.from_angle(i * 2.4 + 0.5) * 0.8
		if not _dry(m.spot):
			m.spot = at
		m.mode = WALK_TO
		m.stop = s["id"]
		m.note = ""
		m.t = 0.0
		m.k = 0
		m.dir = 1
		m.seq = 0
		m.seq_t = 0.0
		m.leap = -1.0
		g.agents.go(m.u, m.spot, true)

## The first point of what they do out there (their own spot when it is done where they stand).
func _first(m: Guest) -> Vector2:
	if m.act.has("to"):
		return _v(m.act["to"])
	if m.act.has("lap"):
		return _v(m.act["lap"][0])
	return m.spot

func _afloat(m: Guest) -> bool:
	return m.act.has("boat") or m.act.has("y")

func _dress(m: Guest) -> void:
	if m.dressed:
		return
	m.dressed = true
	var items: Dictionary = m.act.get("items", {})
	for s: String in items:
		Chars.set_item(m.u.node, s, items[s])
	Chars.set_seat(m.u.node, String(m.act.get("seat", "")))

func _strip(m: Guest) -> void:
	if not m.dressed:
		return
	m.dressed = false
	for s: String in ["r", "l", "prop", "prop2", "head", "back"]:
		Chars.set_item(m.u.node, s, "")
	Chars.set_seat(m.u.node, "")

## A straight line over sand or water. True when there.
func _glide(m: Guest, to: Vector2, speed: float, dt: float) -> bool:
	var u := m.u
	var d := to - u.pos
	var far := d.length()
	if far < 0.04:
		u.vel = 0.0
		return true
	u.pos += d / far * minf(far, speed * dt)
	u.vel = speed
	g.agents._face(u, d, dt)
	return false

func _party(p: Party, dt: float, fair: bool) -> void:
	var all_ready := true
	var any_doing := false
	var leaving := p.at >= p.plan.size()
	var over := false
	if not leaving:
		over = p.t > float(stops[p.plan[p.at]]["secs"]) or not fair or p.t < -120.0
	for m: Guest in p.guests:
		_one(m, dt, over, leaving)
		all_ready = all_ready and (m.mode == READY)
		any_doing = any_doing or m.mode == DO
	if leaving:
		var gone := true
		for m: Guest in p.guests:
			gone = gone and m.mode == READY
		if gone:
			for m: Guest in p.guests:
				m.u.node.queue_free()
			parties.erase(p)
			left += 1
		return
	if any_doing or p.t > 0.0:
		p.t += dt   # the time of the stop runs from when the first of them begins
	else:
		p.t -= dt   # (and nobody waits for ever for one who cannot get there)
	if all_ready:
		if not fair:
			p.at = p.plan.size() - 1   # home
		_next(p)

func _one(m: Guest, dt: float, over: bool, leaving: bool) -> void:
	var u := m.u
	u.at += dt
	m.t += dt
	var anim := "walk"
	match m.mode:
		WALK_TO, HOME:
			u.speed = D.WALK * WALK * (1.5 if g.sky.raining else 1.0)
			anim = "rain_walk" if g.sky.raining else "walk"
			if g.agents.step(u, dt) or m.t > 130.0:
				if m.mode == HOME:
					m.mode = READY
					u.node.visible = false
				elif u.pos.distance_to(m.spot) > 0.7:
					m.mode = READY   # (something stands in the way: they look on from where they got to)
				else:
					longest = maxf(longest, m.t)
					m.mode = IN
					m.t = 0.0
			if over and m.mode == WALK_TO and not leaving:
				m.mode = READY   # (the stop is over before they got there)
		IN:
			_dress(m)
			var first := _first(m)
			if first == m.spot:
				m.mode = DO
			else:
				m.wet = _afloat(m)
				anim = _way(m)
				if _glide(m, first, D.WALK * (0.75 if m.wet else WALK), dt) or m.t > 40.0:
					m.mode = DO
					m.k = 1 if m.act.has("lap") else 0
			m.seq_t = 0.0
		DO:
			anim = _do(m, dt)
			if m.t < dt * 1.5 or m.note != anim:
				m.note = anim
				var key := "%s/%s" % [m.stop, anim]
				played[key] = int(played.get(key, 0)) + 1
			if over and m.leap < 0.0:
				m.mode = OUT
				m.t = 0.0
				m.back = -1
				if m.act.has("lap") and m.wet:   # back the way they came, not across the land
					var lap: Array = m.act["lap"]
					m.back = posmod(m.k - 1, lap.size()) if m.act.get("ring", false) else clampi(m.k - m.dir, 0, lap.size() - 1)
		OUT:
			anim = _way(m)
			if m.t > 150.0:
				u.pos = m.spot
			if m.back >= 0:
				if _glide(m, _v(m.act["lap"][m.back]), maxf(float(m.act.get("pace", 0.4)) * 1.5, 0.5), dt):
					m.back -= 1
					if m.back < 0:
						m.t = 0.0   # (the last stretch, from the head of the lap to the shore, has its own time)
			elif u.pos.distance_to(m.spot) < 0.06 or _glide(m, m.spot, D.WALK * (0.75 if m.wet else WALK), dt) or m.t > 40.0:
				m.wet = false
				_strip(m)
				m.mode = READY
				m.t = 0.0
		READY:
			anim = "idle"
			u.vel = 0.0
	u.anim = anim
	if m.act.has("boat"):
		Chars.set_item(u.node, "prop", (g.agents._ferry_item() if m.act["boat"] is bool else String(m.act["boat"])) if _launched(m) else "")
	if u.node.visible:
		if not Agents.HEADLESS:
			Chars.pose(u.node, anim, u.at)
		_put(m, dt)

## A boat is under them only where there is water for it.
func _launched(m: Guest) -> bool:
	return m.wet and Terrain.water_dist(m.u.pos.x, m.u.pos.y) < 0.12

## What moving out to the act, or back from it, looks like.
func _way(m: Guest) -> String:
	if m.act.has("boat"):
		return String(m.act.get("row", "pole_boat")) if _launched(m) else "walk"
	if not m.wet:
		return "walk"
	return "wade" if Terrain.water_dist(m.u.pos.x, m.u.pos.y) > -0.75 else "swim"

func _do(m: Guest, dt: float) -> String:
	var u := m.u
	var anim: String = m.act.get("anim", "idle")
	if m.act.has("anims"):
		var list: Array = m.act["anims"]
		m.seq_t += dt
		if m.seq_t > float(list[m.seq][1]):
			m.seq_t = 0.0
			m.seq = (m.seq + 1) % list.size()
			if m.act.has("leap") and m.seq == 0 and m.leap < 0.0:
				m.leap = 0.0
				m.leap_from = u.pos
		anim = list[m.seq][0]
	if m.leap >= 0.0:
		return _leap(m, dt)
	if m.act.has("boat") and m.act.has("lap"):
		anim = m.act.get("row", "pole_boat")
	if m.act.has("lap"):
		var lap: Array = m.act["lap"]
		if _glide(m, _v(lap[m.k]), float(m.act.get("pace", 0.4)), dt):
			if m.act.get("ring", false):
				m.k = (m.k + 1) % lap.size()
			else:
				if m.k + m.dir < 0 or m.k + m.dir >= lap.size():
					m.dir = -m.dir
				m.k += m.dir
	else:
		u.vel = 0.0
		if m.act.has("face"):
			g.agents._face(u, _v(m.act["face"]) - u.pos, dt)
	return anim

## Off the raft: a run of three steps and up, down into the sea, a moment under, and back to climb out.
func _leap(m: Guest, dt: float) -> String:
	var u := m.u
	m.leap += dt
	var d := _o(m.act["leap"])
	if m.leap < 0.7:      # through the air
		var f := m.leap / 0.7
		u.pos = m.leap_from + d * f
		m.wy = lerpf(float(m.act["y"]), -0.42, f * f) + 0.3 * sin(f * PI)
		g.agents._face(u, d, dt)
		return "cheer"
	if m.leap < 2.6:      # up again, blowing
		m.wy = lerpf(m.wy, -0.36, minf(1.0, dt * 5.0))
		return "tread"
	if not _glide(m, m.leap_from, 0.5, dt):
		m.wy = lerpf(m.wy, -0.03 if u.pos.distance_to(m.leap_from) > 0.35 else float(m.act["y"]), minf(1.0, dt * 6.0))
		return "swim"
	m.leap = -1.0
	return "idle"

## Where the figure is drawn: on the ground like anybody, or carried by the water.
func _put(m: Guest, dt: float) -> void:
	var u := m.u
	if not m.wet:
		u.lift = 0.0
		u.sl = 0.0
		g.agents._place(u)
		return
	var wd := Terrain.water_dist(u.pos.x, u.pos.y)
	var y: float
	if m.act.has("boat"):
		y = Terrain.WATER_Y + BOAT_Y if wd < 0.12 else g.agents.ground_y(u.pos)
	else:
		if m.leap < 0.0:
			var want := float(m.act.get("y", 0.0))
			if m.mode != DO:   # on the way out or back: as deep as the swimming takes
				want = minf(want, -0.03) if wd < -0.75 else want
			m.wy = move_toward(m.wy, want, dt * 1.2) if absf(m.wy - want) < 0.5 else want
		var deep := smoothstep(0.05, 0.8, -wd)
		y = lerpf(g.agents.ground_y(u.pos), Terrain.WATER_Y + m.wy, 1.0 if m.wy > 0.0 and m.mode == DO else deep)
	u.node.position = Vector3(u.pos.x, y, u.pos.y)
