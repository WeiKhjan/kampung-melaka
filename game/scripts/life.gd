class_name Life
extends RefCounted
## What people do, minute by minute: the working routine at every building, the little chores of the day, the sounds
## that go with a movement, the names people carry and the word for what they are doing. Data only — Agents plays it.
##
## A routine is a list of beats, written as short lines:
##     <animation> <seconds> [x,z[,height]] [f<facing>] [key=value ...]
## x,z are in the building's own footprint (z toward the front), the facing is in degrees (0 = toward the front,
## 90 = toward +x); the camera looks from between the two, so 0..90 shows a face. Without a place the beat is done where the
## last one was. Keys: seat (floor side stool kneel squat legs); r l both head shoulder prop prop2 = things in the hands or
## standing before them ("none" takes away what the animation brings along); go = how they walk there and load = what they carry
## on the way (both arms), lh = on the head; need = only while a workmate at the building is doing that animation (@guest: while a guest is there; @pupil: while
## a child sits at the lesson; with ! before it: only while not);
## at = only at that season of the field (young grow ripe); clk = keep time with the workmate; mood.

class Beat:
	var anim := "idle"
	var secs := 4.0
	var here := true            # stays where the last beat was
	var x := 0.0
	var z := 0.0
	var y := 0.0
	var turn := false
	var face := 0.0             # radians
	var seat := ""
	var r := ""
	var l := ""
	var both := ""
	var head := ""
	var shoulder := ""
	var prop := ""
	var prop2 := ""
	var go := "walk"
	var load := ""
	var lh := ""
	var need := ""
	var at := ""
	var mood := ""
	var clk := false

# One list per worker place. "id" is for every level, "id@3" for that level only.
const WORK := {
	"sawah": [
		["plant 16.8 1.7,2.35 f70 at=young", "wipe_brow 3.6 at=young", "plant 8.4 1.4,2.5 f70 at=young", "look_up 4 at=young",
			"work 9 1.7,2.78 f30 r=hoe at=grow", "wipe_brow 3.6 at=grow", "sow 7.8 1.75,2.5 f50 at=grow", "clap 2.7 f60 at=grow", "wave 3.2 at=grow",
			"harvest 9.6 1.75,2.4 f60 at=ripe", "check_padi 3.8 at=ripe", "harvest 4.8 1.4,2.5 f60 at=ripe", "thresh 10.8 1.5,2.82 f55 load=load_padi go=carry at=ripe"],
		["plant 8.4 2.5,1.9 f45 at=young", "plant 8.4 2.45,2.3 f45 at=young", "drink 4.2 2.55,2.55 f50 at=young",
			"harvest 7.2 2.5,1.95 f50 at=grow", "look_up 5 at=grow", "work 7.5 2.76,2.3 f70 r=hoe at=grow",
			"harvest 7.2 2.5,1.9 f40 at=ripe", "check_padi 3.8 at=ripe", "harvest 7.2 2.5,2.3 f40 at=ripe", "winnow 8.1 2.72,2.72 f45 load=load_padi go=carry at=ripe"],
		["plant 8.4 1.12,2.25 f80 at=young", "wipe_brow 3.6 at=young", "plant 8.4 0.55,2.0 f80 at=young",
			"work 7.5 0.6,2.1 f40 r=hoe at=grow", "talk 4.8 f70 at=grow", "sow 5.2 1.2,2.3 f60 at=grow",
			"harvest 9.6 1.12,2.25 f70 at=ripe", "wipe_brow 3.6 at=ripe", "harvest 4.8 0.55,2.05 f60 at=ripe"],
		["plant 8.4 1.25,1.9 f60 at=young", "look_up 5 at=young", "harvest 7.2 1.3,1.9 f60 at=grow", "idle 4 at=grow", "harvest 9.6 1.25,1.9 f50 at=ripe", "wipe_brow 3.6 at=ripe"],
	],
	"kebun": [
		["pick 16 1.6,1.72 f115", "wipe_brow 3.6", "pick 8 1.95,1.72 f115", "winnow 8.1 2.35,1.75 f40 go=carry load=cargo_rempah", "idle 3"],
		["water_plants 10.4 0.22,1.75 f60", "pick 8 0.3,1.7 f118", "idle 4", "winnow 8.1 2.1,1.75 f50", "wipe_brow 3.6"],
		["pick 8 1.3,1.62 f150", "talk 3.6 f60", "winnow 8.1 1.45,1.95 f50", "water_plants 10.4 1.3,1.8 f-80"],
		["winnow 8.1 2.5,1.72 f45", "pick 8 0.62,1.62 f150", "look_up 5 f45"],
	],
	"kandang": [
		# (pen_...: with the buffalo when it is free for it, a yard chore when it is not: PenBeast. The places and the
		# seconds are those the pen has always had, so that a day at the pen is as long as it was.)
		["pen_feed 9 1.22,1.58 f60", "pen_pat 3", "sweep 8 1.28,1.65 f50", "pen_wash 6 1.12,1.66 f75", "wipe_brow 3.6", "pen_rest 5 1.0,1.66 f30", "pen_rest 4"],
		["pen_lead 9.6 1.3,1.62 f70", "squat 5 1.15,1.68 f60", "pen_pat 9 1.25,1.55 f35", "wipe_brow 3.6"],
		["pen_feed 5.2 1.3,1.66 f40 load=load_padi go=carry", "pen_wash 6 1.12,1.62 f60", "idle 4", "sweep 6.4 1.25,1.68 f80"],
	],
	"lombong": [
		["mine 13.6 1.05,1.3 f115", "wipe_brow 3.6", "mine 6.8", "pan 16 1.42,1.72 f45 go=carry load=load_ore", "check_ore 4"],
		["pan 16 0.95,1.8 f60", "check_ore 4 f50", "mine 10.2 1.25,1.45 f130", "drink 4.2 f50"],
		["mine 10.2 0.75,1.5 f110", "talk 4.8 f60", "pan 8 1.2,1.88 f50 go=carry load=load_ore", "wipe_brow 3.6"],
		["cast_tin 18 1.3,1.75 f30", "smelt 10.8 1.62,1.7 f60", "wipe_brow 3.6 f45", "count 6 1.0,1.85 f30"],
	],
	"lombong@3": [
		["mine 13.6 1.42,1.9 f112", "wipe_brow 3.6 f60", "mine 6.8 f112", "pan 16 1.38,1.72 f45 go=carry load=load_ore", "check_ore 4"],
		["pan 16 0.9,2.0 f60", "check_ore 4 f50", "mine 10.2 0.6,2.1 f112", "drink 4.2 f50"],
		["mine 10.2 0.55,2.05 f112", "talk 4.8 f60", "pan 8 1.2,1.98 f50 go=carry load=load_ore", "wipe_brow 3.6"],
		["cast_tin 18 1.7,1.85 f30", "smelt 10.8 1.62,1.7 f60", "wipe_brow 3.6 f45", "count 6 1.8,1.95 f30"],
	],
	"ladang": [
		["pick 16 0.55,1.68 f110", "wipe_brow 3.6", "pick 8 1.0,1.68 f110", "winnow 8.1 1.6,1.6 f45 go=carry load=cargo_cili", "idle 3"],
		["water_plants 10.4 0.3,1.72 f70", "work 7.5 1.15,1.7 f55 r=hoe", "wipe_brow 3.6", "pick 8 1.5,1.68 f115"],
		["work 7.5 0.8,1.72 f60 r=hoe", "talk 3.6 f50", "water_plants 5.2 0.4,1.75 f70", "look_up 5 f45"],
		["winnow 8.1 1.75,1.75 f45", "work 7.5 1.4,1.8 f60 r=hoe", "drink 4.2 f40"],
	],
	"balak": [   # the yard: what woodcutters do while nothing stands ready to be felled
		["saw_log 12 1.0,1.6 f60", "wipe_brow 3.6", "split_wood 11.4 1.4,1.75 f40", "drink 4.2"],
		["split_wood 11.4 1.55,1.8 f50", "wipe_brow 3.6", "saw_log 9 0.8,1.75 f70", "idle 4"],
		["saw_log 9 1.75,1.95 f60", "talk 4.8", "wipe_brow 3.6"],
		["split_wood 7.6 1.2,1.9 f30", "idle 4", "yawn_stretch 6"],
	],
	"rumah_pelawat": [   # the guides on the verandah over the map; one out by the arch looking for the boat
		["point 5 0.62,1.62,0.35 f90", "talk 4.8 f90", "listen 5 f90", "point 4 f100", "yawn_stretch 5"],
		["look_far 7 1.5,2.6 f180", "wave 3.2 f180", "idle 4 f170", "sweep 9 1.2,2.3 f120", "wipe_brow 3.6"],
		["talk 4.8 1.48,1.62,0.35 f270", "listen 6 f270", "point 4 f270", "drink 4.2 f200"],
		["sweep 9 2.2,2.2 f200", "idle 4", "look_far 7 2.6,2.7 f180", "talk 4.8 f250"],
	],
	"akademi": [   # two at their books on the verandah, a third over the chart in the yard
		["study 16 0.75,1.62,0.35 f0", "count 9", "yawn_stretch 5", "study 12", "talk 4.8 f40"],
		["point 6 2.15,2.3 f10", "look_up 5", "count 10 f350", "talk 4.8 f300", "wipe_brow 3.6"],
		["study 14 1.45,1.62,0.35 f0", "listen 6 f320", "talk 4.8 f320"],
	],
	# the trader on the boards behind the counter (ModelsMarket.KEEP_Y high): the scales, the count, a customer to win over;
	# a third looks after the sacks and the jars behind
	"tukar": [
		["mk_weigh 8 0.92,0.79,0.1 f0", "haggle_sell 9 f10", "wave 3.2 f20", "mk_weigh 8 f0", "talk 4.8 f10"],
		["mk_tally 6 1.26,0.79,0.1 f0", "haggle_sell 9 f0", "talk 4.8 f-20", "mk_tally 6 f0", "wave 3.2 f20"],
		["check_padi 9 0.7,0.52,0.07 f-100", "talk 4.8 f30", "drink 8.4 1.36,0.5,0.07 f60", "wipe_brow 3.6 f40", "listen 5 f20"],
	],
	"tukar@1": [   # one alone does it all
		["mk_weigh 8 0.92,0.79,0.1 f0", "haggle_sell 9 f10", "mk_tally 6 1.26,0.79,0.1 f0", "wave 3.2 f-20", "talk 4.8 f-10"],
	],
	"wayang": [   # behind the screen: the dalang with his puppets (x 1.5), the drummer beside the gongs (x 2.3)
		# (the third number is the height of the boards, ModelsPlay.WAYANG_FLOOR: without it they sat on the earth under the stage)
		["dalang 12 1.5,0.66,0.3 f0", "dalang 12 f0", "dalang 12 f0"],
		["rebana_sit 9.6 2.3,0.52,0.3 f-30", "rebana_sit 6.4 f-30", "clap 2.7 f-30"],
		["flute 12.8 1.95,0.44,0.3 f-20 seat=floor", "listen 6 f-20 seat=floor", "flute 6.4 f-20 seat=floor"],   # whoever lends a hand: the serunai
		["rebana_sit 9.6 0.78,0.66,0.3 f20", "clap 2.7 f20", "rebana_sit 6.4 f20"],                                # ... and a second drum
	],
	# the grill: the pit stands at the sea end of the deck (ModelsPlay.GRILL_PIT); whoever cooks stands behind it (x 0.34) and looks over
	# it to the guests and the camera. The leaf of fish goes round the shore end of the pit to the corner of a table, never over a
	# mat. The list after the last cook is for whoever lends a hand.
	"ikan_bakar": [
		["grill_turn 12 0.34,2.3,0.265 f90", "grill_baste 10", "grill_fan 12", "grill_turn 6", "grill_plate 5", "grill_serve 6 1.14,2.02,0.265 f45 go=carry load=leaf_fish",
			"grill_fan 6 0.34,2.3,0.265 f90", "grill_baste 10", "grill_plate 5", "grill_serve 6 1.14,1.72,0.265 f135 go=carry load=leaf_fish"],
		["grill_fan 12 0.34,2.7,0.265 f90", "grill_turn 12", "grill_baste 10"],
	],
	"ikan_bakar@2": [
		["grill_turn 12 0.34,2.7,0.265 f90", "grill_baste 10", "grill_fan 12", "grill_turn 6"],
		["grill_fan 12 0.34,2.3,0.265 f90", "grill_turn 12", "grill_plate 5", "grill_serve 6 1.14,2.02,0.265 f45 go=carry load=leaf_fish",
			"grill_baste 10 0.34,2.3,0.265 f90", "grill_turn 6", "grill_plate 5", "grill_serve 6 1.14,1.72,0.265 f135 go=carry load=leaf_fish"],
		["grill_baste 10 0.34,1.98,0.265 f90", "grill_turn 12", "grill_fan 12"],
	],
	"ikan_bakar@3": [
		["grill_turn 12 0.34,2.76,0.265 f90", "grill_baste 10", "grill_fan 12", "grill_turn 6"],
		["grill_fan 12 0.34,2.44,0.265 f90", "grill_turn 12", "grill_baste 10"],
		["grill_turn 6 0.34,2.12,0.265 f90", "grill_plate 5", "grill_serve 6 1.14,2.02,0.265 f45 go=carry load=leaf_fish",
			"grill_baste 5 0.34,2.12,0.265 f90", "grill_plate 5", "grill_serve 6 1.14,1.72,0.265 f135 go=carry load=leaf_fish"],
		["grill_baste 10 0.34,1.8,0.265 f90", "grill_turn 12", "grill_fan 12"],
	],
	"semaian": [   # the seed beds: what the foresters do while every clearing is planted
		["water_plants 10.4 0.45,1.31 f20", "plant 8 0.95,1.31 f160", "wipe_brow 3.6", "plant 8 1.3,1.33 f20", "idle 3"],
		["plant 8 0.5,0.92 f170", "water_plants 5.2 0.9,0.92 f170", "look_up 5 f45", "pick 8 1.45,1.1 f80"],
		["pick 8 1.45,1.3 f80", "talk 3.6 f50", "water_plants 10.4 1.1,1.76 f170", "wipe_brow 3.6"],
		["sweep 9 1.0,1.78 f60", "plant 8 0.6,1.76 f170", "drink 4.2 f40"],
	],
	"jeti": [
		["net_cast 19.2 1.0,2.66,0.26 f0", "idle 3", "net_cast 9.6", "squat 5 1.05,2.35,0.26 f60", "wipe_brow 3.6"],
		["net_mend 18 1.15,1.9,0.26 f70 seat=floor", "yawn_stretch 6 f70", "fish 14 1.22,2.2,0.26 f90", "idle 3"],
		["fish 21 1.22,1.6,0.26 f90", "wipe_brow 3.6", "net_mend 12 1.1,1.55,0.26 f60 seat=floor"],
		["fish 14 0.8,2.3,0.26 f-90", "talk 4.8 f60", "net_mend 12 0.9,2.0,0.26 f30 seat=floor"],
	],
	"jeti@3": [   # stand: all of them out from under the roof
		["net_cast 19.2 1.0,2.7,0.26 f0", "idle 3", "net_cast 9.6", "squat 5 1.02,2.62,0.26 f60", "wipe_brow 3.6"],
		["net_mend 18 1.2,2.25,0.26 f70 seat=floor", "yawn_stretch 6 f70", "fish 14 1.22,2.25,0.26 f90", "idle 3"],
		["fish 21 0.62,2.72,0.26 f0", "wipe_brow 3.6", "net_mend 12 0.62,2.66,0.26 f20 seat=floor"],
		["fish 14 0.72,2.25,0.26 f-90", "talk 4.8 f60", "net_mend 12 0.8,2.2,0.26 f30 seat=floor"],
	],
	"kedai": [
		["sell 16 1.42,1.45,0.08 f90", "show_cloth 4 f70", "count 12 1.4,1.05,0.08 f80", "haggle_sell 9 1.42,1.45,0.08 f80", "drink 4.2"],
		["sweep 9.6 1.95,1.2 f60", "haggle_sell 9 1.45,1.9,0.08 f90", "sell 8", "show_cloth 4", "talk 4.8 f60"],
		["count 12 1.42,2.15,0.08 f80", "swat 5", "sell 8 1.42,2.25,0.08 f90", "yawn_stretch 6"],
		["haggle_sell 9 1.45,0.65,0.08 f80", "sweep 6.4 1.95,0.7 f50", "sell 8 1.45,0.75,0.08 f90"],
	],
	"tukang": [
		["smelt 7.2 0.9,1.6 f60", "forge 19.2 0.72,0.86,0.07 f90 prop=none", "wipe_brow 3.6 f60", "forge 12.8 f90 prop=none", "polish 14 0.95,1.62 f45", "idle 2.5"],
		["carve 15 0.5,1.7 f50", "polish 7", "smelt 9 1.15,1.65 f60", "wipe_brow 3.6 f40"],
		["polish 14 1.35,1.78 f30", "carve 10 1.5,1.75 f45", "drink 4.2"],
		["split_wood 11.4 1.75,1.7 f50", "wipe_brow 3.6", "talk 4.8 f20", "carve 10 1.8,1.8 f40"],
	],
	"tukang@3": [
		["smelt 7.2 0.5,1.85 f60", "forge 19.2 0.62,1.75 f75", "wipe_brow 3.6 f50", "forge 12.8 f75", "polish 14 0.4,1.75 f45", "idle 2.5"],
		["carve 15 1.95,1.45 f45", "polish 7", "wipe_brow 3.6 f40"],
		["polish 14 0.25,1.6 f50", "carve 10 0.3,1.7 f45", "drink 4.2"],
		["split_wood 11.4 1.95,1.85 f50", "wipe_brow 3.6", "talk 4.8 f20", "carve 10 1.9,1.95 f40"],
	],
	# The Carpenters' Shed. No saw: the log is split with wedges (the first half of a batch), the halves are dressed with
	# the adze (the second), and what was dressed is pegged into a frame. The places are ModelsWood's (AT_SPLIT ...);
	# the log, the timbers and the frame are the building's own, so the routines bring no work piece (prop=none).
	"bangsal": [
		["split_log 8.8 0.66,1.35 f0 prop=none at=split", "adze_dress 7.2 0.28,1.49 f90 prop=none at=dress", "wipe_brow 2.4 f60 at=dress", "adze_dress 4.8 f90 prop=none at=dress"],
		["adze_dress 7.2 1.12,1.78 f90 prop=none at=split", "peg_joint 6 1.32,1.16 f0 prop=none at=dress", "wipe_brow 2.4 f40 at=dress"],
		["peg_joint 6 1.66,1.16 f0 prop=none at=split", "sweep 6.4 0.98,1.34 f70 at=dress", "wipe_brow 2.4 f50 at=dress"],
		["idle 2.5 1.06,1.42 f300 go=carry load=cargo_kayu at=split", "talk 4 f300 at=split", "adze_dress 7.2 0.28,1.75 f90 prop=none at=dress"],
	],
	# The Charcoal Mound: billets are stood round the mound (the first quarter of a batch), it is covered and tended while
	# it burns (the half in the middle), then opened and the charcoal drawn (the last quarter). They work at the mound's
	# left-hand side and before it, on both sides of its mouth, where they do not stand in each other's way
	# (ModelsWood.beside, STACK_A, STACK_B, HOLE_A, HOLE_B, HOLE_C).
	"busut": [
		["stack_billets 6.9 0.32,1.34 f121 prop=none at=stack", "tend_mound 8 0.32,1.25 f115 prop=none at=tend", "draw_charcoal 6.4 0.7,1.64 f90 prop=none at=draw"],
		["stack_billets 6.9 1.65,1.45 f230 prop=none at=stack", "tend_mound 8 1.58,1.44 f227 prop=none at=tend", "wipe_brow 2.4 f140 at=tend", "water_plants 5.2 1.45,1.35 f304 at=draw", "wipe_brow 2.4 f120 at=draw"],
		["idle 2 0.5,1.74 f150 go=carry load=cargo_kayu at=stack", "tend_mound 8 1.33,1.62 f204 prop=none at=tend", "drink 4.2 1.66,0.62 f40 at=draw", "idle 3 f60 at=draw"],
		["idle 2 0.44,1.02 f100 go=carry load=cargo_kayu at=stack", "sit_floor 8 1.5,0.62 f30 at=tend", "idle 2 1.6,1.7 f100 go=carry load=cargo_arang at=draw", "wipe_brow 2.4 f60 at=draw"],
	],
	# The Fibre Shelter: bark is peeled off a length of terap (the first half of a batch) and beaten flat (the second),
	# while a workmate combs leaf fibre clean under a blade. The places are ModelsCloth's (AT_PEEL, AT_BEAT, AT_COMB).
	"pondok_serat": [
		["peel_bark 13 0.36,1.16 f90 prop=none at=peel", "beat_bark 9.6 0.62,1.56 f0 prop=none at=beat", "wipe_brow 2.4 f50 at=beat"],
		["comb_fibre 12.8 1.52,1.08 f0 prop=none", "drink 4.2 1.18,1.42,0.05 f40", "comb_fibre 12.8 1.52,1.08 f0 prop=none", "check_padi 3.8 1.2,1.4,0.055 f50 prop=none"],
		["twist_yarn 12.8 0.72,0.62,0.05 f40", "idle 2.5 1.1,1.5 f60 go=carry load=cargo_serat", "talk 4.8 f30"],
		["sweep 6.4 1.0,1.52 f60", "sit_floor 9 0.5,0.62,0.05 f30", "idle 2.5 1.1,1.6 f60 go=carry load=cargo_serat"],
	],
	# The Weaving House: all of it on the open verandah (floor 0.3). Fibre is rolled and spun into yarn; then the cloth is
	# woven on a loom tied to a post of the house and to the weaver's back (ModelsCloth.AT_WEAVE, AT_SPIN, AT_TWIST).
	"tenun": [
		["twist_yarn 6.4 0.47,1.08,0.3 f45 at=yarn", "weave_strap 40 0.24,1.5,0.3 f90 prop=none at=weave"],
		["spin_wheel 20.8 1.2,1.2,0.3 f20 prop=none", "twist_yarn 6.4 0.47,1.08,0.3 f45 at=weave", "drink 4.2 f30 at=weave", "show_cloth 3.8 f40 at=weave"],
		["twist_yarn 12.8 0.8,1.06,0.3 f40", "idle 2.5 1.3,1.86 f60 go=carry load=cargo_kain", "talk 4.8 f50"],
		["sweep 6.4 0.9,1.92 f60", "idle 2.5 1.72,1.86 f330 go=carry load=cargo_serat", "talk 4.8 f40"],
	],
	# The Dye Yard: stir the red and brown jars, lift cloth from the indigo jar and watch it turn blue in the air, hang
	# it on the line (ModelsCloth.JARS, VAT, LINES; the basket is at the hanger's right hand).
	"celup": [
		["stir_dye 6 0.34,0.62 f0 prop=none at=stir", "lift_dye 8.4 0.38,1.26 f0 prop=none at=lift", "hang_dyed 7.6 1.31,1.52 f0 prop=dye_basket at=hang", "wipe_brow 2.4 f40 at=hang"],
		["hang_dyed 7.6 1.55,1.52 f0 prop=dye_basket at=stir", "stir_dye 12 0.74,0.62 f0 prop=none at=lift", "stir_dye 12 1.14,0.62 f0 prop=none at=hang", "wipe_brow 2.4 f40 at=hang"],
		["pestle 9 0.62,1.62 f0 prop=none", "stir_dye 9 1.14,0.62 f0 prop=none at=lift", "talk 4.8 0.9,1.5 f40"],
		["sweep 6.4 1.75,1.5 f330", "idle 2.5 1.62,0.98 f40 go=carry load=cargo_kain_celup", "drink 4.2 f30"],
	],
	# The Smelting House. A batch is blown (the first 55 parts in a hundred) and then poured. One sits high at the twin
	# bellows and afterwards ladles the tin into the moulds; the other knocks out the blocks of the last pour and ties
	# them, then washes ore at the trough. The places are ModelsMetal's (SEAT, POUR_AT, KNOCK_AT, WASH_AT); bellows,
	# furnace, moulds and trough are the building's own (prop=none), the fire that breathes is the blower's (prop2).
	"relau": [
		["blow_bellows 12 0.725,1.304,0.12 f110 prop=none at=blow", "pour_tin 10.8 1.14,1.79 f90 prop=none at=pour"],
		["stack_tin 12 1.22,1.84 f90 prop=none at=blow", "pan 8 0.41,1.35 f270 prop=none at=pour"],
		["pan 8 0.41,1.7 f270 prop=none at=blow", "wipe_brow 2.4 f40 at=blow", "idle 2 1.45,1.5 f240 go=carry load=cargo_arang at=pour", "wipe_brow 2.4 1.5,1.62 f240 at=pour"],
		["idle 2 0.5,1.95 f200 go=carry load=cargo_bijih at=blow", "sweep 6.4 1.6,1.15 f70 at=blow", "count 6 1.8,1.72 f300 prop=none at=pour"],
	],
	# The Armourer's Shed. A hide is scraped, the plates are laced on, the cuirass is fitted on its post; meanwhile the
	# other laces or scrapes, so that the two never want the same place. The places are ModelsArmour's (SCRAPE_AT, LACE_AT,
	# FIT_AT); the frame, the post and the cuirass on it are the shed's own (ArmourScene).
	"zirah": [
		["scrape_hide 12 0.38,1.6 f120 prop=none at=scrape", "lace_plates 12.8 1.66,0.98 f45 at=lace", "fit_cuirass 14 1.15,1.42 f90 prop=none prop2=none at=fit"],
		["lace_plates 12.8 1.66,0.98 f45 at=scrape", "scrape_hide 12 0.38,1.6 f120 prop=none at=lace", "lace_plates 12.8 1.66,0.98 f45 at=fit"],
		["sweep 6.4 0.8,1.95 f60", "wipe_brow 2.4", "talk 4.8 f150"],
		["lace_plates 12.8 1.92,1.9 f45", "yawn_stretch 6 f45", "idle 2.5 1.9,0.75 f300 go=carry load=cargo_tarah"],
	],
	# The Cloth Stall: cloth thrown open, measured, folded and shown between two customers (ClothStall.KEEPER is the first
	# place); the headcloths on their blocks behind are put to rights, the money is weighed.
	"gerai_kain": [
		["st_unroll 3.4 0.9,0.68 f0", "st_measure 4.8 f0", "count 6 1.2,0.68 f0 prop=none", "show_cloth 3.8 0.9,0.68 f20", "st_unroll 3.4 f0", "st_measure 4.8 f0", "talk 4.8 1.3,0.68 f30", "idle 3 0.9,0.68 f40"],
	],
	"lihing": [
		["pound 15.6 0.95,1.72 f90 clk=1", "winnow 8.1 f50", "stir 12 0.85,1.7 f60", "brew 16 0.75,1.8 f50", "idle 3"],
		["pound2 7.8 1.34,1.72 f-90 need=pound clk=1", "winnow 10.8 1.55,1.8 f45", "brew 8 1.62,1.6 f60", "wipe_brow 3.6"],
		["fan_fire 12 0.35,1.85 f50", "winnow 8.1 f40", "talk 4.8 f70", "idle 4 f50"],
		["count 6 1.9,1.9 f40", "brew 8 1.85,1.75 f30", "idle 4", "sweep 6.4 1.7,1.95 f60"],
	],
	"lihing@3": [
		["pound 15.6 0.75,2.02 f90 clk=1", "winnow 8.1 f50", "stir 12 0.6,1.95 f45", "brew 16 0.65,2.0 f50", "idle 3"],
		["pound2 7.8 1.17,2.02 f-90 need=pound clk=1", "winnow 10.8 1.5,2.08 f45", "brew 8 2.05,1.7 f50", "wipe_brow 3.6"],
		["fan_fire 12 0.35,1.95 f50", "winnow 8.1 f40", "talk 4.8 f70"],
		["count 6 1.95,2.0 f40", "brew 8 2.08,1.75 f30", "idle 4", "sweep 6.4 1.7,2.05 f60"],
	],
	"sinseh": [
		["sell 16 0.56,1.24 f0", "pestle 14 f30", "count 6 f10", "talk 4.8 f40"],
		["grind 15 1.4,1.85 f45", "pestle 7", "wipe_brow 3.6", "winnow 8.1 1.75,1.85 f50", "idle 3"],
		["pestle 14 1.0,1.78 f50", "brew 8 0.95,1.85 f30", "sweep 6.4 1.1,1.88 f70"],
		["brew 16 1.95,1.6 f40", "fan_fire 12 1.9,1.7 f20", "yawn_stretch 6"],
	],
	"chetti": [
		["count 18 0.83,1.13,0.14 f0", "talk 4.8 f30", "sell 16 1.42,1.72 f45", "count 6 0.83,1.13,0.14 f0", "drink 4.2"],
		["haggle_sell 9 1.05,1.85 f40", "count 12", "idle 3", "sell 8"],
		["idle 4 0.4,1.9 f40", "sweep 8 0.5,1.95 f60", "talk 4.8 f70"],
	],
	# tavern
	"perigi": [
		["draw_water 16.8 0.29,0.864 f150 prop=none", "wipe_brow 3.6 f50", "draw_water 16.8 0.29,0.864 f150 prop=none", "talk 3.6 f60", "idle 3 f45"],
		["wash 12 0.92,0.92 f45", "sweep 8 f60", "idle 3"],
		["talk 6 0.92,0.4 f45", "wipe_brow 3.6", "idle 4"],
	],
	"bomba": [   # the fire watch: jars to keep full, the yard to keep clear, an eye on the sky
		["look_up 4 1.0,1.9 f0", "idle 5 f40", "water_plants 10.4 0.9,0.95 f180 prop=none", "wipe_brow 3.6 f20", "sweep 8 1.15,1.4 f60", "idle 4 f-30"],
		["sweep 8 0.7,1.4 f-40", "look_up 4 f0", "idle 5"],
	],
	"menara": [   # the night watch, up on the lookout
		["idle 7 0.42,0.56 f45", "look_up 4 f45", "point 3 f100", "idle 6 f135", "wave 3 f-45", "idle 8 f-135"],
		["idle 8 0.6,0.42 f-45", "point 3 f-100", "idle 6 f-135", "look_up 4 f45"],
		["idle 6 0.58,0.6 f135", "idle 8 f45", "look_up 4 f100"],
	],
	"kedai_tuak": [
		["tarik 9.6 2.4,0.62 f10", "serve 7 1.1,1.08 f50 need=@guest prop2=none", "talk 4.8 f60 need=@guest", "talk 4.8 2.4,0.62 f30", "serve 7 2.0,1.12 f-60 need=@guest prop2=none", "laugh 2.4 f40 need=@guest", "polish 7 2.4,0.62 f20"],
		["serve 7 2.0,1.55 f90 need=@guest prop2=none", "wave 3.2 f45", "serve 7 1.0,1.5 f-90 need=@guest prop2=none", "sweep 6.4 1.98,1.86 f60", "talk 4.8 f45"],
		["serve 7 1.0,1.86 f130 need=@guest prop2=none", "idle 3 f45", "sweep 6.4 0.98,1.86 f60"],
	],
	"warung": [
		["roti 27 1.16,1.41,0.06 f-50", "wave 3.2 f20", "roti 9 f-50", "tarik 9.6 1.3,1.32,0.06 f25", "wipe_brow 3.6 f30"],
		["chop_food 10 1.84,1.45 f45", "stir 8 1.8,1.62 f45", "taste 4.5", "serve 7 1.2,1.95 f-60 need=@guest prop2=none", "tarik 14.4 1.8,1.5 f40", "talk 4.8 f40"],
		["tarik 9.6 1.62,1.92 f40", "wash 16 2.02,1.5 f50", "wave 3.2 f45"],
		["fan_fire 12 2.0,1.15 f50", "serve 7 0.8,1.5 f-50 need=@guest prop2=none", "sweep 6.4 1.5,2.05 f60"],
	],
	"tabib": [
		["heal 20 0.5,1.45,0.36 f90 prop=none need=@guest", "pestle 14 0.5,1.45,0.36 f60", "idle 4", "talk 4.8 f60"],
		["grind 15 0.62,1.98 f45", "pestle 7", "fan_fire 12 0.75,1.98 f35", "wipe_brow 3.6"],
		["pick 16 1.25,2.0 f100", "wipe_brow 3.6 f45", "water_plants 10.4 1.5,2.05 f110"],
	],
	"hospital": [
		["heal 10 1.51,1.07,0.3 f0 prop=none need=@guest", "talk 4.8 1.51,1.07,0.3 f30", "pestle 14 f20", "idle 3"],
		["hang 15 0.95,2.6 f20", "wash 16 1.5,2.55 f40", "stir 8 0.75,2.65 f45", "wipe_brow 3.6 f45"],
		["pestle 14 2.62,0.8,0.3 f0", "idle 4", "talk 4.8 f40"],
		["sweep 9.6 1.75,2.25,0.02 f60", "wash 16 1.85,2.5 f30", "wipe_brow 3.6"],
	],
	"hospital@3": [
		["heal 10 1.56,1.0,0.3 f0 prop=none need=@guest", "talk 4.8 1.56,1.0,0.3 f30", "pestle 14 f20", "idle 3"],
		["hang 15 0.55,2.62 f20", "wash 16 0.6,2.95 f40", "stir 8 0.5,2.8 f45", "wipe_brow 3.6 f45"],
		["pestle 14 2.5,2.9 f45", "idle 4", "fan_fire 9 2.4,2.95 f30", "talk 4.8 f40"],
		["sweep 9.6 1.35,3.0 f60", "wash 16 1.5,3.02 f30", "wipe_brow 3.6"],
	],
	"sekolah": [
		# the lesson only while children sit before the teacher (need=@pupil); alone, the teacher reads, looks out for them and sweeps
		["teach 18 0.4,1.44,0.33 f90 prop=none need=@pupil", "talk 4.8 f70 need=@pupil", "teach_count 7.5 f90 need=@pupil", "clap 2.7 f80 need=@pupil", "point 6 f90 need=@pupil",
			"teach_check 7 0.62,1.52,0.33 f80 need=@pupil", "listen 6.4 f80 need=@pupil",
			"study 14 0.4,1.44,0.33 f90 need=!@pupil", "look_up 4 f60 need=!@pupil", "sweep 8 0.95,2.65 f60 need=!@pupil", "yawn_stretch 5 f45 need=!@pupil"],
		["study 16 1.0,2.72 f45", "sweep 8 0.95,2.65 f60", "wave 3.2 f45"],
		["sweep 9.6 1.36,2.56,0.02 f50", "study 16 1.3,2.7 f40", "yawn_stretch 6 f45"],
	],
	"pasar": [
		["sell 16 0.7,0.22 f10", "show_cloth 4 f30", "haggle_sell 9 f10", "clap 1.8 f30"],
		["haggle_sell 9 2.52,0.22 f20", "sell 8", "talk 4.8 f-20", "wave 3.2 f20"],
		["tarik 9.6 1.65,2.1 f45", "sell 8", "wave 3.2 f30", "tarik 4.8"],
		["count 6 1.05,2.82 f40", "haggle_sell 9 f50", "clap 1.8 f40", "wave 3.2 f30", "sell 8 f40"],
	],
	"pemburu": [   # at the lodge between two hunts
		["fan_fire 12 1.05,1.95 f40", "polish 7 1.2,1.9 f50", "sit 8 f45"],
		["carve 10 0.6,1.85 f50", "yawn_stretch 6 f40", "polish 7"],
		["polish 14 1.75,1.85 f30", "wipe_brow 3.6", "talk 4.8 f-20"],
		["fan_fire 6 1.5,2.05 f20", "idle 5 f45", "look_up 5"],
	],
}
# When nothing can be made: why is plain to see.
const IDLE := {
	"no_input": [["swat_sit 20 prop2=stool_low", "yawn_stretch 6", "swat_sit 10 prop2=stool_low"], ["doze 14 prop2=stool_low", "look_up 5", "swat 10"], ["swat 10", "yawn_stretch 6"], ["idle 9", "swat_sit 20 prop2=stool_low"]],
	"stock_full": [["sit_bench 16 prop2=sacks", "yawn_stretch 6", "sit_bench 10 prop2=sacks"], ["idle 7", "sit_bench 14 prop2=sacks", "look_up 5"]],
	"enough": [["sit_bench 16 prop2=sacks", "yawn_stretch 6", "sit_bench 10 prop2=sacks"], ["drink 8.4", "sit_bench 14 prop2=sacks", "look_up 5"]],
	"": [["idle 9", "yawn_stretch 6", "look_up 5"]],
	"guest": [["talk 6 0.29,0.864 f135", "wipe_brow 3.6 0.29,0.864 f150", "talk 5 0.29,0.864 f135"]],   # the Well's keeper, while somebody of a household draws (HomeWater)
}

## The ritual leaders, on their own spot before the place of worship: nothing but what anyone may see from the road. No image
## of anything worshipped, and never a word of any scripture.
const KEEPER := {
	"masjid": ["idle 9", "doa 14", "talk 7.2 f40", "study 16 seat=floor f30", "idle 6"],
	"tokong": ["sweep 9.6 f30", "incense 20 f180 prop=none", "idle 9", "talk 7.2 f40"],
	"kuil": ["idle 6", "aarti 20 f150", "bell 9.6 f30", "talk 7.2 f40", "kolam_draw 16 f45"],
	"kaamatan": ["winnow 10.8 f30", "idle 6 f20", "sweep 9.6 f30", "talk 7.2 f20"],
	"gawai": ["sweep 9.6 f60", "winnow 10.8 f50", "idle 6 f40", "talk 7.2 f50"],
}

static func keeper(id: String) -> Array:
	return _read("keeper:" + id, KEEPER.get(id, ["idle 9"]))

## The little things people do before work, by their own door: [anim, seconds, prop fixes]. Which one depends on the person and the day.
const MORNING := ["yawn_stretch 6 f45", "sweep 9.6 f60", "feed 9 f50", "wash 12 f50", "hang 7.5 f40", "split_wood 7.6 f50", "fan_fire 9 f40", "water_plants 5.2 f60"]
## A rest in the shade at noon.
const NOON := ["eat 12 seat=floor f45", "drink 8.4 f50", "sit_floor 12 f45", "doze 14 seat=floor f45", "flute 12.8 f45", "sit_floor 9 f50", "ketupat_weave 12 f45"]

## The routines of a workshop that is on its better way (Ways), where the work itself looks different: the smithy that
## burns charcoal has a helper at the twin bellows; the mine that sends its ore to the Smelting House casts nothing.
## Read as WORK is (work(id, lvl, slot, true)); a workshop that is not named here keeps its usual routine.
const BETTER := {
	"tukang": [
		["forge 19.2 0.72,0.86,0.07 f90 prop=none", "wipe_brow 3.6 f60", "forge 12.8 f90 prop=none", "polish 14 1.12,1.93 f45", "idle 2.5"],
		["blow_bellows 12 0.2,1.64,0.12 f95 prop=none", "wipe_brow 2.4", "blow_bellows 9.6 prop=none", "carve 10 1.58,1.94 f50"],
		["polish 14 1.35,1.78 f30", "carve 10 f45", "drink 4.2"],
		["split_wood 11.4 1.75,1.7 f50", "wipe_brow 3.6", "talk 4.8 f20", "carve 10 1.8,1.8 f40"],
	],
	"tukang@3": [
		["forge 19.2 1.12,1.93 f80", "wipe_brow 3.6 f50", "forge 12.8 f80", "polish 14 f45", "idle 2.5"],
		["blow_bellows 12 0.2,1.64,0.12 f95 prop=none", "wipe_brow 2.4", "blow_bellows 9.6 prop=none", "polish 7 1.95,1.45 f45"],
		["polish 14 1.97,0.95 f45", "carve 10 1.97,1.1 f45", "drink 4.2"],
		["split_wood 11.4 1.95,1.85 f50", "wipe_brow 3.6", "talk 4.8 f20", "carve 10 1.9,1.95 f40"],
	],
	"lombong": [
		["mine 13.6 1.05,1.3 f115", "wipe_brow 3.6", "mine 6.8", "pan 16 1.42,1.72 f45 go=carry load=load_ore", "check_ore 4"],
		["pan 16 0.95,1.8 f60", "check_ore 4 f50", "mine 10.2 1.25,1.45 f130", "drink 4.2 f50"],
		["mine 10.2 0.75,1.5 f110", "talk 4.8 f60", "pan 8 1.2,1.88 f50 go=carry load=load_ore", "wipe_brow 3.6"],
		["check_ore 8 1.3,1.75 f30", "idle 2.5 1.0,1.85 f30 go=carry load=cargo_bijih", "wipe_brow 3.6 f45", "check_ore 4 1.62,1.7 f60 go=carry load=load_ore"],
	],
	"lombong@3": [
		["mine 13.6 1.42,1.9 f112", "wipe_brow 3.6 f60", "mine 6.8 f112", "pan 16 1.38,1.72 f45 go=carry load=load_ore", "check_ore 4"],
		["pan 16 0.9,2.0 f60", "check_ore 4 f50", "mine 10.2 0.6,2.1 f112", "drink 4.2 f50"],
		["mine 10.2 0.55,2.05 f112", "talk 4.8 f60", "pan 8 1.2,1.98 f50 go=carry load=load_ore", "wipe_brow 3.6"],
		["check_ore 8 1.7,1.85 f30", "idle 2.5 1.8,1.95 f30 go=carry load=cargo_bijih", "wipe_brow 3.6 f45", "check_ore 4 1.62,1.7 f60 go=carry load=load_ore"],
	],
}

## The sound that goes with a movement: animation -> [phase of the cycle 0..1, sound, loudness], ... Played as the
## figure itself passes that phase, so a hammer is heard when it lands whatever the person's own tempo.
## What somebody's doing sounds like: movement -> [[point of the movement 0..1, sound (a name of Sfx.SOUNDS), loudness,
## optionally the chance that it comes at all]]. Heard only near the view (Agents._heard). New doings: a row at the end.
const SOUND := {
	"plant": [[0.07, "plant", 0.5], [0.19, "plant", 0.5], [0.32, "plant", 0.5], [0.44, "plant", 0.5], [0.57, "plant", 0.5], [0.7, "plant", 0.5]],
	"thresh": [[0.24, "thresh", 0.8], [0.59, "thresh", 0.8], [0.78, "rustle", 0.4]],
	"winnow": [[0.45, "rustle", 0.35]],
	"harvest": [[0.22, "rustle", 0.5], [0.42, "rustle", 0.5]],
	"sow": [[0.4, "rustle", 0.3]],
	"pick": [[0.3, "rustle", 0.35], [0.7, "rustle", 0.35]],
	"pound": [[0.66, "pound", 0.7]],
	"pound2": [[0.16, "pound", 0.6]],
	"water_plants": [[0.2, "water_draw", 0.4], [0.6, "pour_water", 0.6]],
	"feed": [[0.3, "hens", 0.8]],
	"work": [[0.61, "hoe", 0.6]],
	"chop": [[0.55, "chop", 0.9]],
	"split_wood": [[0.36, "chop", 0.8]],
	"saw_log": [[0.02, "saw", 0.7]],
	"net_cast": [[0.36, "net_splash", 0.9], [0.8, "fish_flop", 0.6]],
	"fish": [[0.68, "net_splash", 0.35]],
	"mine": [[0.61, "pick", 0.8]],
	"check_padi": [[0.34, "rustle", 0.32]],
	"check_ore": [[0.18, "fletch", 0.24], [0.32, "fletch", 0.2]],
	"taste": [[0.14, "stir_pot", 0.3]],
	"show_cloth": [[0.27, "rustle", 0.5], [0.83, "rustle", 0.3]],
	"pan": [[0.05, "pan_wash", 0.7], [0.25, "pan_wash", 0.7], [0.52, "ore_drop", 0.4]],
	"smelt": [[0.12, "bellows", 0.8], [0.62, "bellows", 0.8]],
	"cast_tin": [[0.45, "ember_hiss", 0.5]],
	"scrape_hide": [[0.09, "fletch", 0.7], [0.34, "fletch", 0.7], [0.59, "fletch", 0.7]],   # the knife bites and goes down the hide
	"lace_plates": [[0.36, "creak", 0.35], [0.66, "creak", 0.25]],   # rattan drawn tight
	"fit_cuirass": [[0.089, "tap", 0.8], [0.16, "tap", 0.8], [0.231, "tap", 0.8], [0.389, "tap", 0.7], [0.46, "tap", 0.7], [0.6, "creak", 0.25]],
	"tie_armour": [[0.26, "creak", 0.35], [0.76, "creak", 0.35]],
	"blow_bellows": [[0.02, "bellows", 0.8], [0.52, "bellows", 0.8]],
	"pour_tin": [[0.5, "ember_hiss", 0.6]],
	"stack_tin": [[0.18, "tap", 0.6], [0.275, "tap", 0.6], [0.72, "clang", 0.3]],
	"forge": [[0.076, "hammer_anvil", 0.9], [0.172, "hammer_anvil", 0.9], [0.269, "hammer_anvil", 0.9], [0.366, "hammer_anvil", 0.9], [0.516, "hammer_anvil", 0.5],
		[0.578, "hammer_anvil", 0.5], [0.641, "hammer_anvil", 0.5], [0.75, "quench", 0.4]],
	"polish": [[0.1, "fletch", 0.4], [0.4, "fletch", 0.4]],
	"build_post": [[0.155, "pound", 0.9], [0.33, "pound", 0.9], [0.503, "pound", 0.9], [0.64, "creak", 0.4], [0.86, "pound", 0.55], [0.97, "pound", 0.55]],   # site
	"carve": [[0.08, "fletch", 0.5], [0.33, "fletch", 0.5]],
	"weave": [[0.3, "loom", 0.7], [0.8, "loom", 0.7]],
	"grind": [[0.25, "mortar", 0.5]],
	"pestle": [[0.1, "mortar", 0.6]],
	"stir": [[0.1, "stir_pot", 0.6]],
	"brew": [[0.12, "stir_pot", 0.4], [0.62, "cup", 0.4]],
	"chop_food": [[0.127, "chop", 0.25], [0.203, "chop", 0.25], [0.279, "chop", 0.25], [0.355, "chop", 0.25], [0.431, "chop", 0.25], [0.507, "chop", 0.25]],
	"serve": [[0.28, "cup", 0.6]],
	"sell": [[0.2, "scales", 0.6], [0.78, "coin_count", 0.5]],
	"count": [[0.03, "abacus", 0.6], [0.3, "abacus", 0.6], [0.63, "coin_count", 0.6]],
	"roti": [[0.038, "roti_slap", 0.9], [0.093, "roti_slap", 0.9], [0.149, "roti_slap", 0.9], [0.31, "cloth", 0.4], [0.577, "cloth", 0.4], [0.9, "sizzle", 0.8]],
	"tarik": [[0.1, "pour_tea", 0.8], [0.6, "pour_tea", 0.8]],
	"sweep": [[0.15, "broom", 0.6]],
	# the wood chain: the maul on the wedges, the adze's bite, the peg driven and the rattan drawn tight; a billet set down,
	# earth beaten firm and the hiss that answers the pole; charcoal raked and tipped
	"split_log": [[0.216, "mallet", 0.9], [0.5, "mallet", 0.9], [0.755, "mallet", 1.0]],
	"adze_dress": [[0.41, "chop", 0.45], [0.79, "chop", 0.35]],
	"peg_joint": [[0.152, "tap", 0.6], [0.235, "tap", 0.6], [0.318, "tap", 0.7], [0.88, "creak", 0.35]],
	"stack_billets": [[0.21, "mallet", 0.3]],
	"tend_mound": [[0.088, "sack_drop", 0.4], [0.188, "sack_drop", 0.4], [0.288, "sack_drop", 0.4], [0.388, "sack_drop", 0.4], [0.7, "rustle", 0.4], [0.77, "ember_hiss", 0.7]],
	"draw_charcoal": [[0.115, "rustle", 0.45], [0.268, "rustle", 0.45], [0.42, "rustle", 0.45], [0.69, "ore_drop", 0.3], [0.86, "ore_drop", 0.3]],
	# the cloth chain: bark torn from the wood and thumped flat, a leaf drawn under the blade; the whirr of the wheel, the
	# stick beaten down on the cloth twice and the shuttle; the pole in the jar, the cloth that comes up dripping
	"peel_bark": [[0.09, "rustle", 0.5], [0.26, "rustle", 0.5], [0.44, "rustle", 0.5], [0.61, "rustle", 0.5], [0.72, "creak", 0.25]],
	"beat_bark": [[0.125, "pound", 0.55], [0.375, "pound", 0.55], [0.625, "pound", 0.55], [0.875, "pound", 0.55]],
	"comb_fibre": [[0.09, "fletch", 0.4], [0.28, "fletch", 0.4], [0.47, "fletch", 0.4], [0.62, "rustle", 0.4]],
	"twist_yarn": [[0.06, "cloth", 0.25], [0.25, "cloth", 0.25], [0.44, "cloth", 0.25]],
	"spin_wheel": [[0.04, "top_spin", 0.4], [0.5, "creak", 0.2]],
	"weave_strap": [[0.078, "loom", 0.8], [0.156, "loom", 0.8], [0.34, "fletch", 0.35], [0.578, "loom", 0.8], [0.656, "loom", 0.8], [0.84, "fletch", 0.35]],
	"stir_dye": [[0.1, "stir_pot", 0.5], [0.6, "water_plop", 0.35]],
	"lift_dye": [[0.09, "water_draw", 0.6], [0.25, "pour_water", 0.45], [0.38, "water_plop", 0.5], [0.5, "water_plop", 0.4], [0.62, "water_plop", 0.3]],
	"hang_dyed": [[0.31, "cloth", 0.7], [0.43, "tap", 0.3], [0.53, "tap", 0.3], [0.68, "cloth", 0.4]],
	# the cloth stall: the bolt that runs out along the boards, a hand over the cloth; the cloth along the arm, three times;
	# the headcloth wound and pulled tight; a sleeve patted
	"st_unroll": [[0.2, "fletch", 0.5], [0.3, "cloth", 0.7], [0.52, "rustle", 0.3], [0.7, "rustle", 0.3]],
	"st_measure": [[0.1, "cloth", 0.4], [0.39, "cloth", 0.4], [0.68, "cloth", 0.4], [0.92, "tap", 0.2]],
	"st_offer": [[0.25, "cloth", 0.25]],
	"st_tie": [[0.2, "cloth", 0.4], [0.35, "cloth", 0.4], [0.66, "rustle", 0.4]],
	"st_show": [[0.15, "footsteps", 0.2], [0.35, "footsteps", 0.2], [0.55, "footsteps", 0.2], [0.76, "cloth", 0.3], [0.86, "cloth", 0.3]],
	"wash": [[0.08, "water_draw", 0.4], [0.42, "pour_water", 0.5], [0.84, "cloth", 0.6]],
	"hang": [[0.27, "cloth", 0.7]],
	"draw_water": [[0.16, "water_draw", 0.7], [0.74, "pour_water", 0.7]],
	"fan_fire": [[0.1, "ember_hiss", 0.3]],
	"grill_turn": [[0.12, "ember_hiss", 0.2], [0.56, "sizzle", 0.7]],
	"grill_baste": [[0.32, "sizzle", 0.5]],
	"grill_fan": [[0.1, "ember_hiss", 0.3]],
	"grill_serve": [[0.24, "cup", 0.4]],
	"study": [[0.6, "page", 0.5]],
	"laugh": [[0.15, "laugh", 0.5]],
	"clap": [[0.4, "clap", 0.25]],
	"swat": [[0.3, "fly_buzz", 0.6], [0.74, "swat", 0.6]],
	"swat_sit": [[0.3, "fly_buzz", 0.6], [0.74, "swat", 0.6]],
	"shout": [[0.12, "work_call", 0.8]],
	"cat_play": [[0.62, "cat", 0.7]],
	"gasing": [[0.4, "top_spin", 0.8]],
	"flute": [],
	"bell": [[0.2, "handbell", 0.5], [0.7, "handbell", 0.5]],
	"kompang": [[0.1, "hand_drum", 0.5], [0.6, "hand_drum", 0.5]],
	"rebana_sit": [[0.1, "hand_drum", 0.5], [0.6, "hand_drum", 0.5]],
	"sape": [[0.05, "sape_phrase", 0.8]],
	"belikan": [[0.02, "belikan_phrase", 0.8]],
	"gong_beat": [[0.3, "gong_small", 0.5]],
	"gong_mourn": [[0.3, "gong_small", 0.5]],
	"skip_rope": [[0.9, "footsteps", 0.6]],
	# what is heard where the view is (Sfx follows the camera). A fourth number is a chance: the sound comes only now
	# and then (thrown with the sound's own dice, not the kampung's).
	# at a stall: the seller names a price and the buyer answers; a buyer alone is heard less often
	"haggle_sell": [[0.08, "haggle", 0.55, 0.6]],
	"haggle": [[0.3, "haggle", 0.45, 0.35]],
	# on the water: the pole going down, the blade of a paddle going in
	"pole_boat": [[0.12, "pole_dip", 0.6]],
	"paddle_l": [[0.06, "oar", 0.5, 0.6]],
	"paddle_r": [[0.06, "oar", 0.5, 0.6]],
	# in the water: an arm coming over, water flung with both hands (and a laugh), a dive and coming up again
	"swim": [[0.25, "water_plop", 0.35, 0.6]],
	"tread": [[0.5, "water_plop", 0.25, 0.3]],
	"splash": [[0.5, "net_splash", 0.4], [0.64, "laugh", 0.4, 0.2]],
	"goggle_dive": [[0.56, "water_plop", 0.5], [0.89, "net_splash", 0.3]],
	"bail": [[0.6, "pour_water", 0.5]],
	# children at play: a shriek of laughter now and then from whoever is "it", and when the counting is done
	"tag": [[0.5, "children_laugh", 0.45, 0.04]],
	"hide_count": [[0.92, "children_laugh", 0.4, 0.5]],
	# at the cradle: the sling creaks, and once in a long while she hums (the lullaby's own gap keeps it rare)
	"cradle": [[0.2, "creak", 0.15, 0.3], [0.5, "lullaby", 0.5, 0.15]],
	"reap_ears": [[0.09, "rustle", 0.3], [0.34, "rustle", 0.3], [0.59, "rustle", 0.3]],   # the knife in the palm (AnimsRice)
}

# ---------- reading the beats ----------

static var _cache := {}

static func beat(line: String) -> Beat:
	var b := Beat.new()
	var w := line.split(" ", false)
	b.anim = w[0]
	b.secs = float(w[1])
	for k in range(2, w.size()):
		var s := w[k]
		if s.contains("="):
			var v := s.get_slice("=", 1)
			match s.get_slice("=", 0):
				"seat": b.seat = "" if v == "none" else v
				"r": b.r = v
				"l": b.l = v
				"both": b.both = v
				"head": b.head = v
				"shoulder": b.shoulder = v
				"prop": b.prop = v
				"prop2": b.prop2 = v
				"go": b.go = v
				"load": b.load = v
				"lh": b.lh = v
				"need": b.need = v
				"at": b.at = v
				"mood": b.mood = v
				"clk": b.clk = true
				_: push_error("beat: " + line)
		elif s.begins_with("f"):
			b.turn = true
			b.face = deg_to_rad(float(s.substr(1)))
		else:
			var p := s.split(",")
			b.here = false
			b.x = float(p[0])
			b.z = float(p[1])
			b.y = float(p[2]) if p.size() > 2 else 0.0
	return b

static func _read(key: String, lines: Array) -> Array:
	if not _cache.has(key):
		var out: Array = []
		var y := 0.0
		for s: String in lines:
			var b := beat(s)
			if b.here:
				b.y = y      # still on the same floor
			y = b.y
			out.append(b)
		_cache[key] = out
	return _cache[key]

## The working routine of worker place `slot` at a building.
static func work(id: String, lvl: int, slot: int, better := false) -> Array:
	var key := "%s@%d" % [id, lvl]
	if better and BETTER.has(id):   # the routine of its better way: places as they are written
		var lb: Array = BETTER[key] if BETTER.has(key) else BETTER[id]
		return _read("+%s/%d" % [key, slot % lb.size()], lb[slot % lb.size()])
	if not WORK.has(key):
		key = id
	if not WORK.has(key):
		return _read("none", ["idle 6"])
	var l: Array = WORK[key]
	var s := slot % l.size()
	if raw:
		return _read("%s/%d" % [key, s], l[s])
	var own := "%s@%d/%d" % [id, lvl, s]
	if not _cache.has(own):
		var out: Array = []
		var y := 0.0
		for k in (l[s] as Array).size():
			var b := beat(l[s][k])
			if LifeSpots.AT.has("%s/%d" % [own, k]):
				var v: Vector3 = LifeSpots.AT["%s/%d" % [own, k]]
				b.x = v.x
				b.y = v.y
				b.z = v.z
			if b.here:
				b.y = y
			y = b.y
			out.append(b)
		_cache[own] = out
	return _cache[own]

static var raw := false      # the audit wants the places as they are written

static func idle(why: String, slot: int) -> Array:
	var key := why if IDLE.has(why) else ""
	var l: Array = IDLE[key]
	var s := slot % l.size()
	return _read("idle:%s/%d" % [key, s], l[s])

static func chore(which: Array, n: int) -> Beat:
	var s: String = which[posmod(n, which.size())]
	if not _cache.has(s):
		_cache[s] = beat(s)
	return _cache[s]

## Which part of the year a field is in.
static func season(prog: float) -> String:
	return "young" if prog < 0.3 else ("grow" if prog < 0.8 else "ripe")

## Workshops whose work changes as a batch goes on: [up to this share of the batch, the step]. Their routines name the
## step with at=, as a field's name the season, and a beat ends when its step is over (WoodScene moves what lies
## there by the same shares).
const STAGES := {
	"bangsal": [[0.5, "split"], [1.0, "dress"]],
	"busut": [[0.25, "stack"], [0.75, "tend"], [1.0, "draw"]],
	"pondok_serat": [[0.5, "peel"], [1.0, "beat"]],
	"tenun": [[0.2, "yarn"], [1.0, "weave"]],
	"celup": [[0.22, "stir"], [0.6, "lift"], [1.0, "hang"]],
	"relau": [[0.55, "blow"], [1.0, "pour"]],
	"zirah": [[0.4, "scrape"], [0.75, "lace"], [1.0, "fit"]],
}

## The step a building's batch is at: for a field, its season.
static func stage(id: String, prog: float) -> String:
	if not STAGES.has(id):
		return season(prog)
	for s: Array in STAGES[id]:
		if prog < float(s[0]):
			return s[1]
	return STAGES[id][-1][1]

## What each community's musicians bring to the square of an evening.
const TUNE := {"melayu": "rebana_sit", "cina": "erhu", "india": "flute", "kadazan": "gong_beat", "iban": "belikan"}

# ---------- names ----------

## Everyday given names, men then women, by community. No titles, no heroes of legend, no names of the divine.
## Chinese names carry their characters after a bar. For a native reader to go over: see the notes with this stage.
const NAMES := {
	"melayu": [["Kassim", "Hamid", "Jusoh", "Leman", "Mamat", "Saman", "Dollah", "Salleh", "Bakar", "Tahir", "Seman", "Deris", "Hitam", "Puteh"],
		["Melur", "Kiah", "Minah", "Cempaka", "Zainab", "Salmah", "Kuntum", "Halimah", "Dayang", "Seroja", "Kesuma", "Mawar", "Limah", "Senah"]],
	"cina": [["Ah Seng|阿成", "Boon Kee|文记", "Chin Huat|振发", "Kok Leong|国良", "Hock Soon|福顺", "Teck Guan|德源", "Beng Chuan|明泉", "Soon Lee|顺利", "Eng Hoe|荣和", "Swee Lim|瑞林", "Kim Tiong|金忠"],
		["Siew Eng|秀英", "Yuet Ngo|月娥", "Yoke Lian|玉莲", "Kwai Fah|桂花", "Choy Foong|彩凤", "Sook Fun|淑芬", "Poh Choo|宝珠", "Choon Mooi|春梅", "Ah Lan|阿兰", "Siew Ling|秀玲"]],
	"india": [["Muthu", "Raman", "Velu", "Sundaram", "Mani", "Nagappan", "Chelliah", "Kandan", "Rengasamy", "Maruthu", "Ponnan"],
		["Valli", "Kamala", "Ponni", "Malliga", "Thangam", "Selvi", "Pushpa", "Kanmani", "Poongodi", "Meena", "Rasathi"]],
	"kadazan": [["Gumbilai", "Majimbun", "Gantang", "Lakim", "Sikul", "Angkangon", "Kinsuan", "Guntin"],
		["Rumbiah", "Sualin", "Lunsin", "Ansung", "Baimin", "Gunih", "Jaimi", "Bianti"]],
	"iban": [["Linggir", "Jugah", "Ngumbang", "Munan", "Bantin", "Unggang", "Layang", "Ensing", "Unting", "Lintong"],
		["Lulong", "Suri", "Selaka", "Tambong", "Mindu", "Sendi", "Rinda", "Dara", "Telusa", "Bunsu"]],
}

static func name_count(comm: String, fem: bool) -> int:
	return (NAMES[comm][1 if fem else 0] as Array).size()

static func name_of(comm: String, fem: bool, n: int) -> String:
	var l: Array = NAMES[comm][1 if fem else 0]
	var s: String = l[posmod(n, l.size())]
	return s if not s.contains("|") else s.get_slice("|", 1 if L.lang == 0 else 0)

# ---------- what somebody is doing, in a word or two ----------

## animation -> language key.
const DOING := {
	"check_padi": "do_check_padi", "check_ore": "do_check_ore", "taste": "do_taste", "show_cloth": "do_show_cloth",
	"work": "do_hoe", "plant": "do_plant", "harvest": "do_harvest", "thresh": "do_thresh", "winnow": "do_winnow", "pound": "do_pound", "pound2": "do_pound", "sow": "do_sow",
	"split_log": "do_split_log", "adze_dress": "do_adze", "peg_joint": "do_peg", "stack_billets": "do_stack_billets", "tend_mound": "do_tend_mound", "draw_charcoal": "do_draw_charcoal",
	"peel_bark": "do_peel_bark", "beat_bark": "do_beat_bark", "comb_fibre": "do_comb_fibre", "twist_yarn": "do_twist_yarn", "spin_wheel": "do_spin_wheel", "weave_strap": "do_weave_strap",
	"stir_dye": "do_stir_dye", "lift_dye": "do_lift_dye", "hang_dyed": "do_hang_dyed",
	"water_plants": "do_water", "pick": "do_pick", "feed": "do_feed", "chop": "do_chop", "fell": "do_chop", "split_wood": "do_split", "saw_log": "do_saw", "net_cast": "do_net",
	"net_mend": "do_mend", "fish": "do_fish", "mine": "do_mine", "pan": "do_pan", "smelt": "do_smelt", "cast_tin": "do_cast", "blow_bellows": "do_blow", "pour_tin": "do_pour", "stack_tin": "do_stack", "scrape_hide": "do_scrape_hide", "lace_plates": "do_lace", "fit_cuirass": "do_fit", "offer_cuirass": "do_tie_armour", "tie_armour": "do_tie_armour", "be_fitted": "do_fitted", "forge": "do_forge", "polish": "do_polish",
	"weave": "do_weave", "batik": "do_weave", "carve": "do_carve", "pot": "do_pot", "grind": "do_grind", "pestle": "do_grind", "stir": "do_cook", "chop_food": "do_cook", "serve": "do_serve",
	"sell": "do_sell", "haggle_sell": "do_sell", "count": "do_count", "brew": "do_brew", "sweep": "do_sweep", "wash": "do_wash", "hang": "do_hang", "draw_water": "do_water",
	"grill_turn": "do_cook", "grill_baste": "do_cook", "grill_plate": "do_cook", "grill_fan": "do_fire", "grill_serve": "do_serve",
	"fan_fire": "do_fire", "teach": "do_teach", "study": "do_read", "heal": "do_heal", "haggle": "do_shop", "point": "do_shop", "roti": "do_roti", "tarik": "do_tarik",
	"eat": "do_eat", "drink": "do_drink", "tuak_toast": "do_drink", "doze": "do_doze", "yawn_stretch": "do_stretch", "swat": "do_wait", "swat_sit": "do_wait", "sit_bench": "do_rest",
	"sit": "do_rest", "sit_floor": "do_rest", "squat": "do_rest", "wipe_brow": "do_rest", "talk": "do_chat", "listen": "do_chat", "laugh": "do_chat", "greet": "do_greet",
	"solat": "do_pray", "doa": "do_pray", "incense": "do_pray", "kneel_pray": "do_pray", "offer": "do_pray", "aarti": "do_pray", "chant": "do_pray", "bless": "do_pray", "miring": "do_pray",
	"bell": "do_pray", "kolam_draw": "do_kolam", "ketupat_weave": "do_ketupat", "flute": "do_music", "erhu": "do_music", "sape": "do_music", "belikan": "do_music", "gong_beat": "do_music", "rebana_sit": "do_music", "kompang": "do_music",
	"dance_free": "do_dance", "sumazau": "do_dance", "ngajat": "do_dance", "joget": "do_dance", "clap": "do_watch", "watch": "do_watch", "look_up": "do_look", "silat": "do_train", "lie_sick": "do_sick",
	"kite": "do_play", "kite_led": "do_play", "gasing": "do_play", "congkak": "do_play", "congkak_b": "do_play", "sepak": "do_play", "sepak_b": "do_play", "batu_seremban": "do_play", "marbles": "do_play", "tag": "do_play",
	"hide_count": "do_play", "skip_rope": "do_play", "cat_play": "do_cat", "sleep": "do_sleep", "carry": "do_carry", "carry_head": "do_carry", "carry_pole": "do_carry", "carry_log": "do_carry",
	"lift_up": "do_carry", "set_down": "do_carry", "lamp_up": "do_lamp", "shelter": "do_shelter", "rain_walk": "do_walk", "call_in": "do_call", "shout": "do_call", "run": "do_hurry", "throw": "do_hunt",
	"attack": "do_fight", "child_skip": "do_play", "walk": "do_walk", "stroll": "do_walk", "tipsy_walk": "do_sway", "merry": "do_merry",   # tavern
	 "wave": "do_greet", "idle": "do_look", "build_post": "do_build",   # site
	"pen_feed": "do_feed", "pen_rest": "do_rest", "pen_pat": "do_buffalo", "pen_wash": "do_buffalo", "pen_lead": "do_buffalo",   # the pen's buffalo
	"hurt_sit": "do_hurt_wait", "hurt_drink": "do_hurt_wait", "hurt_hail": "do_hurt_wait", "hurt_doze": "do_hurt_wait", "hurt_lie": "do_hurt_wait",
	"hurt_walk": "do_hurt_walk", "hurt_well": "do_stretch",   # wounded warriors (Wounded)
	"mk_browse": "do_shop", "mk_pick": "do_shop", "mk_pay": "do_shop", "mk_give": "do_shop", "mk_take": "do_shop", "mk_weigh": "do_sell", "mk_tally": "do_count",   # at the counter (Market)
	"leaf_meal": "do_shade", "leaf_drink": "do_shade", "hat_nap": "do_shade", "hat_doze": "do_shade", "lamp_light": "do_lamp", "jar_wash": "do_freshen", "lamp_walk": "do_lamp", "torch_walk": "do_round", "torch_look": "do_round",   # the hours of the day (DayLife)
	"tale_tell": "do_tale", "tale_hear": "do_tale_hear", "tale_laugh": "do_tale_hear", "lap_hold": "do_tale_hear", "lap_sleep": "do_sleep",
	"st_unroll": "do_st_unroll", "st_measure": "do_st_measure", "st_offer": "do_st_offer", "st_tie": "do_st_tie", "st_show": "do_st_show",   # at the cloth stall (ClothStall)
	"reap_ears": "do_harvest",
	"shelter_sit": "do_shelter", "leaf_wait": "do_leaf",   # out of the rain (Dry)
}

static func doing(u) -> String:
	if not u.node.visible:
		return "do_sleep" if u.ill <= 0.0 else "do_sick"
	if u.ill > 0.0:
		return "do_sick"
	if u.aboard and u.anim != "angle":
		return "do_boat"
	if is_instance_of(u.director, Later.of("water_play")) or (u.led and u.state == "led" and Later.of("water_play").MINE.has(u.anim)):
		return "do_splash"
	if is_instance_of(u.director, Later.of("day_life")):
		return (u.director).doing(u)
	if u.walking:
		return "do_work"
	if u.led and u.seat != "" and u.anim != "eat":
		return "do_rest"
	match u.state:
		"to_work", "work_walk", "to_tree", "to_log", "pickup": return "do_to_work"
		"thread_go", "thread_quay", "thread_off", "thread_home": return "do_fetch_fine" if u.work != null and u.work.id == Later.of("cloth_stall").ID else "do_fetch_thread"
		"home": return "do_home" if u.tipsy <= 0 else "do_sway"   # tavern
		"hunt": return "do_hunt"
		"gaze": return "do_gaze"
		"mk_go": return "do_shop"
		"mk_home": return "do_home"
		"school": return "do_learn"
	return DOING.get(u.anim, "do_look")
