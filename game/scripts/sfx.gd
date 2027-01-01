class_name Sfx
extends Node
## Sound: effects, music, and a soundscape that follows the hour, the place and the buildings in view.
##
## Every file in assets/audio is synthesised by tools/make_audio.py (nothing sampled or downloaded).
## That tool also rewrites the tables between the "generated" markers below - do not edit them by hand.
##
## WIRING (main.gd, once the nodes exist; all three are optional and may stay null):
##     sfx.sky = sky        # hour, night, rain   -> time-of-day bed and automatic music
##     sfx.rig = rig        # camera focus + zoom -> place sounds, play_at() loudness and left / right
##     sfx.game = game      # game.blds           -> every building's own voice when zoomed in on it
## If rig / game are left unset, Sfx looks for properties called "rig" and "game" on its parent.
## Nothing sounds before start() (browsers only allow sound after the first tap).
##
## ONE-SHOTS
##     play(name, gain := 1.0)                 interface and other unplaced sounds
##     play_at(name, world_pos, gain := 1.0)   a sound in the world: loudness from how far the spot is from the
##                                             camera focus and from the zoom, left / right from where it is on
##                                             screen. Call it freely - far or zoomed-out sounds cost nothing.
##   A name with several takes ("chop" -> chop1..n) picks one at random, never the same twice running, with a
##   little pitch and loudness variation. Each name has its own minimum gap; interface sounds have their own
##   players and are never dropped; when the world players are all busy a new sound replaces a quieter one.
##   Unknown names give one warning and are ignored.
##
## MUSIC
##     set_music(id, fade := 2.0)    cross-fade to a track and hold it until clear_music()
##     clear_music(fade := 3.0)      back to automatic
##     auto_music := true            day / evening / night by sky.t when no track is held
##   ids are the keys of MUSIC below: day, evening, night, sampan (an original rowing song, for harbour or
##   river scenes: never played automatically), fest_raya, fest_cny, fest_deepavali, fest_thaipusam,
##   fest_kaamatan, fest_gawai, fest_national, fest_wedding, fest_mourning
##   (files: music_<id>.ogg, or <id>.ogg for fest_*; a track loads when first asked for).
##   While a fest_* track is held it is loudest when the camera is on the balai.
##
## SOUNDSCAPE (automatic; re-read four times a second and blended smoothly)
##   Hour:   dawn chorus (sky.t 0.93..0.2), thinner birds through the day, cicadas where trees stand in the
##           heat after noon (amb_cicada), the last birds and the first frogs at dusk, crickets / geckos /
##           frogs by night, owls at night, far thunder. Rain sounds of what it falls on: amb_thatch among
##           the houses, amb_canopy under trees, amb_rain in the open between.
##   Place:  what the camera looks at, from Terrain's static helpers. Come close and the place is what you
##           hear - the music steps back for it (DUCK); from the whole-island view only a faint blend is left.
##             the beach            amb_sea     surf on the sand, within reach of the waterline
##             out over the sea     amb_swell   open water beyond the surf
##             the river            amb_river   (Kinabalu's is a mountain stream: mostly amb_stream)
##             brook and rapids     amb_stream  the tributary of Taman Negara, white water over stones
##             the waterfall        amb_fall    sites 0 and 1
##             ponds, the creek     amb_pond    still water
##             the forest's edge    amb_jungle  leaves, soft insects, far calls (and amb_bamboo where bamboo grows)
##             deep forest          amb_forest  the hush under the canopy
##             groves, palms        amb_leaves  a stand of trees in the meadow, coconut palms on the sand
##             open meadow          amb_meadow  grass in the breeze, by day
##             high ground          amb_wind
##             among the houses     amb_kampung the village at large, by day
##           "Within reach" grows with the zoom (about half of what is on screen), so a river at the edge of
##           a wide view is heard faintly and the one you have zoomed in on fills the ear. Each site has its
##           own balance and wildlife (SITE_MIX; 0 Kuala Melaka: gentle surf, gulls; 1 Kinabalu: a stream,
##           wind, owls; 2 Langkawi: surf all round, sea eagles; 3 Taman Negara: loudest jungle, a far tiger
##           at night; 4 Rajang: big water, hornbills).
##   Buildings: the nearest BLD_VOICES buildings to the focus each get a voice from BUILDING_SOUNDS -
##           clear when zoomed in, gone at whole-island zoom. A building sounds busy only while it works
##           (Bld.idle_reason == "" when that field exists, else workers > 0); a shop that is short of
##           goods or hands gets its "idle" voice (a fly and a swat); asleep buildings use "night" if given;
##           one with visitors (the eating house in the evening, the garden, the hall) uses "guests".
##     set_scene({"sea": 0.6, "crowd": 0.3}, fade := 1.5)   extra layers by hand, on top of the automatic ones
##                                                          (keys: a loop name with or without "amb_")
##     auto_scene(focus, terrain := null)                   the place layers for a spot (called automatically
##                                                          while auto_place is true)
##     auto_place, auto_buildings, auto_life := true        switch the automatic parts off one by one
##     voices(), layers(), place()                          what is sounding now (for tests and debugging)
##     mix()                                                the levels the players are really given, and how many sound
##
## THE LISTENER is the view: the middle of the picture (rig.target and where the view is aimed beside it) and
## its width (rig.zoom, and how much nearer the picture is drawn: rig.tight). Zoomed in, the place and the
## strokes of its work are clear; zoomed out, all of it is one soft whole, and with the whole land on the screen
## no single building is heard any more and a stroke of work is a quarter of what it is close by.
## HOW MANY: at most WORLD_VOICES one-shots, BLD_VOICES buildings and BED_VOICES beds at once (SAVER_... in the
## Saver setting). When more beds are wanted than BED_WANT the faintest are left out; a bed always fades, it is
## never cut, and it begins from next to nothing. No bed loop is shorter than twenty seconds unless it is so even
## that its turn cannot be told (tools/test_sound.gd measures both).
## SITTING BACK (TV mode): set sitting_back, or leave it to Moments.touring, which is read by itself: the music
## of the day steps back to SIT_MUSIC and the beds come up to SIT_BEDS over a few seconds. Feast music stays.
##
## LEVELS: Prefs.sound mutes effects and soundscape, Prefs.music the music. vol_music, vol_world (effects and
## soundscape) and vol_ui are plain multipliers (0..1+) for a settings screen to drive later.
## WEB: the web export plays "samples": a sound is decoded whole the first time it plays and then stays in
## memory until the page closes (about 0.35 MB a second of sound, so about 27 MB a music track). So
## everything loads lazily, and once web_sample_budget seconds of music and beds have been decoded, those
## that are new are streamed instead. A stream costs no memory, but on a build without threads it is mixed
## between frames: it crackles when a frame runs long and buzzes without end once the town is big enough for
## every frame to be long. So the budget is as large as the device allows (web_budget), the effects (short,
## about 340 s in all, and samples whatever is done) are not counted against it, and the three tracks of the
## day keep their place in it whatever comes first. On a threaded web build set loops_as_streams = true
## before start() and all music and beds stream.
## Phones and desktop builds stream everything already; none of this applies there.
##
## SOUND NAMES (the keys of SOUNDS below; kind 0 = interface, 1 = world). A name with takes is one name:
## play("chop"), never "chop2"; "thunder" is thunder1..3.
##   interface: tap, pop, coin, build, good, warn, error, alarm, win, upgrade, quest, unlock, page, camera
##   work: chop, tree_fall, saw, hoe, plant, thresh, pound, net_splash, fish_flop, hammer_anvil, bellows, quench,
##       pick, pan_wash, ore_drop, rock_fall, cart_rail, loom, stir_pot, sizzle, roti_slap, pour_tea, pour_water,
##       cup, broom, water_draw, footsteps, footsteps_plank, cart, sack_drop, creak, rustle
##   animals: rooster, hens, duck, buffalo, cat, deer_call, tiger_growl, tiger_roar, tiger_far, hornbill, monkey,
##       gecko, frog, owl, gull, sea_eagle, bird_song, bird_lone, fly_buzz, kingfisher, woodpecker, merbok (the
##       zebra dove), pigeon, cicada, grasshopper, bee_pass
##   people (wordless): baby_cry, children_laugh, laugh, cough, cheer, clap, kiai, work_call, vendor_call,
##       chatter (two people meeting), haggle (a buyer and a seller), hum_tune, lullaby
##   town and ceremony: drum_call, gong_big, gong_small, gong_phrase, bell_temple, beduk, handbell, shop_bell,
##       conch, ship_horn_conch, wood_fish, clapper, silat_drum, hand_drum, lion_drum_hit, cymbal_crash,
##       kompang_roll, sape_phrase, belikan_phrase, top_spin, swat, coin_tin, coin_count, abacus, scales, mortar, drawer, cloth,
##       stamp, bowstring, fletch, chalk, spoon_stir, plates, ox_bell, congkak, bucket, flag_flap, kite_hum
##   fire and weather: firework_launch, firework_burst_small, firework_burst_big, firework_crackle,
##       firecracker_string, bamboo_cannon, fountain_fizz, ember_hiss, thunder, wave_wash, leaf_gust, fish_jump,
##       water_plop
##   on and in the water: oar (a paddle's stroke), pole_dip (a boat's pole), splash_leap (somebody jumping in)
##   What people are seen doing names its own sound in Life.SOUND (a row there is all a new doing needs).
## LOOPS (set_scene keys, also used by the automatic soundscape): the keys of LOOPS below. A bed at full
##   weight plays at about -24 dB + its gain there; the place beds are the loudest, then the buildings' own.

const DIR := "res://assets/audio/"
const UI_VOICES := 4
const WORLD_VOICES := 12
const BLD_VOICES := 5          # buildings heard at once
const BED_VOICES := 10         # beds sounding at once, those that are fading out among them...
const BED_WANT := 8            # ...and so many are asked for: the faintest give way, and two more may be on their way out
const SAVER_WORLD := 8         # the same three in the Saver setting (Prefs.low): a small phone mixes fewer
const SAVER_BLD := 3
const SAVER_BEDS := 7
const SAVER_WANT := 5
const SIT_MUSIC := 0.6         # sitting back (TV mode): the music of the day steps back to this...
const SIT_BEDS := 1.25         # ...and the place comes up a little (feast music stays as it is)
const PAN_WIDTH := 0.7         # 1 = hard left / right at the screen edges
const MUSIC_DB := -7.0
const AMB_DB := 0.0            # beds: each has its own gain in LOOPS
const NEAR_ZOOM := 8.0         # at this zoom and closer the place under the camera is heard in full
const FAR_ZOOM := 30.0         # from here outward only a faint blend of it is left...
const FAR_GAIN := 0.3          # ...this much
const DUCK := 0.55             # how far the music steps back when the camera has come close to a place or a building
const PLACE_SUM := 1.3         # the place beds together never carry more than this (as power): a river mouth is not twice as loud as a river
const LAYER_FADE := 1.2        # seconds, roughly, for a bed to follow the camera or the hour
const RIGHT := Vector3(0.70710678, 0.0, -0.70710678)   # screen-right on the ground, as CamRig pans

#<generated>
# name: [takes, 1 = .ogg / 0 = .wav, kind (0 interface, 1 world), gain dB, least gap ms, pitch spread]
const SOUNDS := {
	"abacus": [3, 1, 1, -13.0, 300, 0.05],
	"alarm": [1, 1, 0, -4.0, 1500, 0.00],
	"baby_cry": [2, 1, 1, -9.0, 3000, 0.03],
	"bamboo_cannon": [2, 1, 1, -3.0, 1000, 0.04],
	"beduk": [1, 1, 1, -3.0, 6000, 0.00],
	"bee_pass": [2, 1, 1, -14.0, 2500, 0.06],
	"belikan_phrase": [2, 1, 1, -8.0, 5000, 0.00],
	"bell_temple": [1, 1, 1, -6.0, 3000, 0.00],
	"bellows": [2, 1, 1, -9.0, 700, 0.04],
	"bird_lone": [3, 1, 1, -12.0, 2500, 0.03],
	"bird_song": [5, 1, 1, -12.0, 1500, 0.03],
	"body_fall": [2, 0, 1, -9.0, 300, 0.06],
	"bowstring": [2, 1, 1, -9.0, 400, 0.05],
	"broom": [3, 1, 1, -10.0, 350, 0.05],
	"bucket": [2, 1, 1, -11.0, 1500, 0.04],
	"buffalo": [2, 1, 1, -8.0, 1500, 0.03],
	"build": [1, 1, 0, -6.0, 120, 0.00],
	"camera": [1, 0, 0, -8.0, 300, 0.00],
	"cart": [2, 1, 1, -9.0, 1500, 0.04],
	"cart_rail": [1, 1, 1, -9.0, 2500, 0.04],
	"cat": [2, 1, 1, -11.0, 1000, 0.03],
	"chalk": [3, 1, 1, -13.0, 600, 0.05],
	"chatter": [3, 1, 1, -11.0, 2500, 0.03],
	"cheer": [2, 1, 1, -7.0, 2500, 0.04],
	"children_laugh": [2, 1, 1, -10.0, 2000, 0.03],
	"chop": [4, 0, 1, -7.0, 110, 0.05],
	"cicada": [2, 1, 1, -14.0, 4000, 0.05],
	"clang": [3, 0, 1, -8.0, 120, 0.05],
	"clap": [2, 1, 1, -9.0, 2000, 0.04],
	"clapper": [2, 1, 1, -9.0, 1500, 0.03],
	"cloth": [2, 1, 1, -13.0, 1200, 0.04],
	"coin": [2, 1, 0, -8.0, 70, 0.02],
	"coin_count": [2, 1, 1, -12.0, 700, 0.04],
	"coin_tin": [3, 0, 1, -9.0, 150, 0.04],
	"conch": [1, 1, 1, -8.0, 3000, 0.00],
	"congkak": [3, 1, 1, -12.0, 900, 0.05],
	"cough": [2, 1, 1, -13.0, 2000, 0.03],
	"creak": [3, 1, 1, -11.0, 800, 0.06],
	"cup": [3, 0, 1, -11.0, 150, 0.05],
	"cymbal_crash": [2, 1, 1, -8.0, 300, 0.02],
	"deer_call": [2, 1, 1, -9.0, 1000, 0.03],
	"drawer": [2, 1, 1, -12.0, 800, 0.05],
	"drum_call": [1, 1, 1, -3.0, 4000, 0.00],
	"duck": [2, 1, 1, -10.0, 500, 0.03],
	"ember_hiss": [2, 1, 1, -10.0, 200, 0.05],
	"error": [1, 1, 0, -8.0, 250, 0.00],
	"firecracker_string": [2, 1, 1, -5.0, 1500, 0.04],
	"firework_burst_big": [2, 1, 1, -3.0, 250, 0.04],
	"firework_burst_small": [3, 1, 1, -6.0, 120, 0.06],
	"firework_crackle": [2, 1, 1, -9.0, 400, 0.04],
	"firework_launch": [2, 1, 1, -9.0, 300, 0.04],
	"fish_flop": [3, 1, 1, -9.0, 200, 0.06],
	"fish_jump": [3, 1, 1, -11.0, 1500, 0.06],
	"flag_flap": [2, 1, 1, -12.0, 1500, 0.06],
	"fletch": [2, 1, 1, -13.0, 400, 0.06],
	"fly_buzz": [2, 1, 1, -14.0, 1500, 0.04],
	"footsteps": [3, 0, 1, -13.0, 140, 0.07],
	"footsteps_plank": [3, 0, 1, -12.0, 140, 0.07],
	"fountain_fizz": [1, 1, 1, -10.0, 1500, 0.04],
	"frog": [3, 1, 1, -12.0, 700, 0.03],
	"gecko": [2, 1, 1, -11.0, 2500, 0.03],
	"gong_big": [1, 1, 1, -3.0, 3000, 0.00],
	"gong_phrase": [1, 1, 1, -6.0, 6000, 0.00],
	"gong_small": [2, 1, 1, -7.0, 1500, 0.00],
	"good": [1, 1, 0, -8.0, 200, 0.00],
	"grasshopper": [2, 1, 1, -14.0, 2500, 0.06],
	"gull": [3, 1, 1, -11.0, 1500, 0.03],
	"haggle": [3, 1, 1, -11.0, 4000, 0.03],
	"hammer_anvil": [4, 1, 1, -7.0, 110, 0.03],
	"hand_drum": [3, 1, 1, -8.0, 250, 0.03],
	"handbell": [2, 1, 1, -10.0, 500, 0.00],
	"hens": [3, 1, 1, -11.0, 500, 0.03],
	"hit": [4, 0, 1, -8.0, 70, 0.06],
	"hit_heavy": [3, 0, 1, -6.0, 120, 0.05],
	"hoe": [3, 0, 1, -8.0, 120, 0.06],
	"hornbill": [2, 1, 1, -9.0, 2000, 0.03],
	"hum_tune": [2, 1, 1, -13.0, 5000, 0.02],
	"kiai": [3, 1, 1, -9.0, 500, 0.03],
	"kingfisher": [2, 1, 1, -12.0, 5000, 0.03],
	"kite_hum": [2, 1, 1, -13.0, 4000, 0.04],
	"kompang_roll": [1, 1, 1, -5.0, 2500, 0.00],
	"laugh": [3, 1, 1, -11.0, 1500, 0.03],
	"leaf_gust": [3, 1, 1, -12.0, 1500, 0.06],
	"lion_drum_hit": [3, 1, 1, -4.0, 120, 0.02],
	"loom": [3, 1, 1, -9.0, 300, 0.04],
	"lullaby": [2, 1, 1, -14.0, 70000, 0.01],
	"mallet": [4, 0, 1, -6.0, 110, 0.05],
	"merbok": [3, 1, 1, -12.0, 3000, 0.03],
	"monkey": [2, 1, 1, -10.0, 1500, 0.03],
	"mortar": [2, 1, 1, -11.0, 1200, 0.04],
	"net_splash": [2, 1, 1, -7.0, 600, 0.04],
	"oar": [3, 1, 1, -11.0, 700, 0.06],
	"ore_drop": [3, 1, 1, -8.0, 160, 0.05],
	"owl": [3, 1, 1, -10.0, 3000, 0.03],
	"ox_bell": [2, 1, 1, -11.0, 2500, 0.03],
	"page": [2, 0, 0, -12.0, 90, 0.05],
	"pan_wash": [2, 1, 1, -9.0, 900, 0.04],
	"pick": [4, 1, 1, -7.0, 120, 0.05],
	"pigeon": [2, 1, 1, -12.0, 2500, 0.04],
	"plant": [3, 0, 1, -9.0, 120, 0.06],
	"plates": [2, 1, 1, -12.0, 900, 0.05],
	"pole_dip": [2, 1, 1, -11.0, 1200, 0.05],
	"pop": [1, 0, 0, -9.0, 130, 0.06],
	"pound": [3, 1, 1, -6.0, 140, 0.05],
	"pour_tea": [2, 1, 1, -9.0, 1200, 0.04],
	"pour_water": [2, 1, 1, -10.0, 800, 0.04],
	"quench": [1, 1, 1, -8.0, 2500, 0.04],
	"quest": [1, 1, 0, -8.0, 400, 0.00],
	"rock_fall": [2, 1, 1, -7.0, 1500, 0.04],
	"rooster": [2, 1, 1, -7.0, 2500, 0.03],
	"roti_slap": [3, 0, 1, -7.0, 200, 0.05],
	"rustle": [3, 1, 1, -14.0, 400, 0.07],
	"sack_drop": [2, 0, 1, -8.0, 500, 0.06],
	"sape_phrase": [2, 1, 1, -7.0, 6000, 0.00],
	"saw": [3, 1, 1, -8.0, 500, 0.04],
	"scales": [2, 1, 1, -13.0, 800, 0.04],
	"sea_eagle": [2, 1, 1, -10.0, 2500, 0.03],
	"ship_horn_conch": [1, 1, 1, -5.0, 5000, 0.00],
	"shop_bell": [1, 1, 1, -12.0, 1500, 0.03],
	"silat_drum": [1, 1, 1, -6.0, 3000, 0.00],
	"sizzle": [2, 1, 1, -10.0, 800, 0.04],
	"splash_leap": [2, 1, 1, -8.0, 900, 0.05],
	"spoon_stir": [2, 1, 1, -13.0, 1500, 0.04],
	"stamp": [2, 0, 1, -7.0, 200, 0.05],
	"stir_pot": [2, 1, 1, -10.0, 500, 0.04],
	"swat": [2, 0, 1, -8.0, 400, 0.05],
	"swing": [3, 0, 1, -13.0, 120, 0.07],
	"tap": [1, 0, 0, -10.0, 50, 0.05],
	"thresh": [3, 1, 1, -8.0, 160, 0.05],
	"thunder": [3, 1, 1, -5.0, 6000, 0.03],
	"tiger_far": [2, 1, 1, -8.0, 5000, 0.03],
	"tiger_growl": [2, 1, 1, -6.0, 2000, 0.03],
	"tiger_roar": [2, 1, 1, -3.0, 3000, 0.03],
	"top_spin": [1, 1, 1, -12.0, 3000, 0.04],
	"tree_fall": [2, 1, 1, -4.0, 1500, 0.03],
	"unlock": [1, 1, 0, -7.0, 500, 0.00],
	"upgrade": [1, 1, 0, -6.0, 600, 0.00],
	"vendor_call": [3, 1, 1, -9.0, 2500, 0.03],
	"warn": [1, 1, 0, -6.0, 400, 0.00],
	"water_draw": [2, 1, 1, -8.0, 1500, 0.04],
	"water_plop": [3, 0, 1, -12.0, 300, 0.08],
	"wave_wash": [3, 1, 1, -10.0, 2500, 0.04],
	"win": [1, 1, 0, -5.0, 1500, 0.00],
	"wood_crack": [3, 1, 1, -5.0, 900, 0.03],
	"wood_fish": [2, 1, 1, -10.0, 1500, 0.03],
	"woodpecker": [3, 1, 1, -12.0, 2500, 0.05],
	"work_call": [2, 1, 1, -9.0, 2500, 0.03],
}
# loop: gain dB
const LOOPS := {
	"amb_bamboo": -9.0, "amb_bees": -15.0, "amb_bubble": -15.0, "amb_canopy": -10.0, "amb_chat": -4.0,
	"amb_cicada": -13.0, "amb_class": -4.0, "amb_crowd": -6.0, "amb_dawn": -10.0, "amb_day": -11.0,
	"amb_drone": -12.0, "amb_fall": -4.0, "amb_feast": -6.0, "amb_fire": -13.0, "amb_forest": -6.0,
	"amb_jungle": -7.0, "amb_kampung": -13.0, "amb_lap": -9.0, "amb_leaves": -7.0, "amb_meadow": -9.0,
	"amb_murmur": -10.0, "amb_night": -11.0, "amb_pond": -15.0, "amb_rain": -9.0, "amb_river": -6.0,
	"amb_sea": -3.0, "amb_stream": -7.0, "amb_swell": -7.0, "amb_thatch": -10.0, "amb_trickle": -12.0,
	"amb_wind": -8.0,
}
# music id: gain dB
const MUSIC := {
	"day": 0.0, "evening": 0.0, "night": 0.0, "sampan": 0.0, "fest_raya": 0.0, "fest_cny": 0.0,
	"fest_deepavali": 0.0, "fest_thaipusam": 0.0, "fest_kaamatan": 0.0, "fest_gawai": 0.0, "fest_national": 0.0, "fest_wedding": 0.0,
	"fest_mourning": 0.0,
}
#</generated>

## A fly and a swat: the voice of a shop with nothing to do.
const IDLE := {"shots": ["fly_buzz", "fly_buzz", "swat"], "every": [6.0, 15.0], "gain": 0.5}
const CREAK := {"shots": ["creak"], "every": [14.0, 30.0], "gain": 0.5}
const HOME_NIGHT := {"shots": ["creak", "creak", "creak", "lullaby"], "every": [14.0, 30.0], "gain": 0.5}   # (the lullaby's own least gap keeps it rare: about once a minute among sleeping houses)
const LAP := {"loop": "amb_lap", "shots": ["creak", "wave_wash", "water_plop"], "every": [9.0, 20.0], "gain": 0.7}
const TRICKLE := {"loop": "amb_trickle", "shots": ["frog", "water_plop"], "every": [7.0, 16.0], "gain": 0.7}
const POND_NIGHT := {"loop": "amb_pond", "shots": ["frog", "frog", "water_plop"], "every": [5.0, 12.0], "gain": 0.7}
const GRAVES := {"loop": "amb_wind", "shots": ["bird_lone", "leaf_gust"], "every": [16.0, 36.0], "when": "day", "gain": 0.45, "night": {"loop": "amb_wind", "gain": 0.35}}

## id -> {"loop": name or [names], "shots": [names; repeat one to make it commoner], "every": [min_s, max_s],
##        "when": "work" | "day" | "evening" | "night" | "always", "gain": 1.0,
##        "idle": {...} used while short of goods / hands, "night": {...} used at night when not working,
##        "dusk": {...} used around sunset, "guests": {...} used while visitors sit there,
##        "full": {...} used while its own shelf is full (else that counts as idle)}
## Every building of D.B has a voice here except paths, fences and the pieces that would only stand silent.
const BUILDING_SOUNDS := {
	# ---- the kampung ----
	"istana": {"loop": "amb_murmur", "shots": ["gong_small", "gong_small", "gong_big", "footsteps", "chatter"], "every": [12.0, 28.0], "when": "day", "gain": 0.8, "night": CREAK},
	"rumah": {"loop": "amb_murmur", "shots": ["stir_pot", "stir_pot", "pound", "cup", "broom", "hens", "baby_cry", "hum_tune", "chatter"], "every": [5.0, 12.0], "when": "day", "gain": 0.6,
		"dusk": {"loop": "amb_murmur", "shots": ["stir_pot", "cup", "plates", "lullaby", "chatter"], "every": [5.0, 11.0], "gain": 0.6}, "night": HOME_NIGHT},
	"rumah_panjang": {"loop": "amb_murmur", "shots": ["loom", "loom", "pound", "children_laugh", "rooster", "hens", "cup", "chatter", "hum_tune"], "every": [3.5, 8.0], "when": "day", "gain": 0.8, "night": HOME_NIGHT},
	"gudang": {"shots": ["sack_drop", "sack_drop", "cart", "abacus", "footsteps", "chatter"], "every": [4.5, 10.0], "when": "day"},
	"perigi": {"shots": ["water_draw", "creak", "pour_water", "bucket", "water_plop", "chatter"], "every": [5.0, 11.0], "when": "day"},
	# ---- food ----
	"sawah": {"loop": "amb_trickle", "shots": ["hoe", "plant", "plant", "thresh", "buffalo", "frog", "hum_tune"], "every": [2.5, 6.0], "when": "work", "idle": TRICKLE, "night": TRICKLE},
	"ladang": {"shots": ["hoe", "plant", "plant", "rustle", "hum_tune", "grasshopper"], "every": [3.0, 7.0], "when": "work", "idle": {"shots": ["grasshopper", "rustle"], "every": [8.0, 18.0], "gain": 0.5}},
	"jeti": {"loop": "amb_lap", "shots": ["net_splash", "fish_flop", "creak", "gull", "wave_wash", "fish_jump", "oar"], "every": [3.0, 7.0], "when": "work", "idle": LAP, "night": LAP},
	"kandang": {"shots": ["buffalo", "ox_bell", "rustle", "water_plop", "ox_bell", "rustle"], "every": [3.0, 8.0], "when": "day", "night": {"shots": ["rustle"], "every": [18.0, 40.0], "gain": 0.4}},
	"pemburu": {"shots": ["bowstring", "fletch", "fletch", "deer_call", "woodpecker"], "every": [4.5, 10.0], "when": "work"},
	"balak": {"shots": ["chop", "chop", "chop", "saw", "saw", "tree_fall", "work_call"], "every": [1.6, 4.0], "when": "work"},
	# ---- trade and craft ----
	"kebun": {"loop": "amb_bees", "shots": ["rustle", "rustle", "bird_song", "bee_pass", "leaf_gust"], "every": [3.5, 8.0], "when": "work", "gain": 0.8},
	"lombong": {"shots": ["pick", "pick", "pick", "rock_fall", "pan_wash", "cart_rail", "ore_drop"], "every": [1.8, 4.5], "when": "work"},
	"kedai": {"loop": "amb_murmur", "shots": ["abacus", "abacus", "coin_count", "shop_bell", "cup", "chatter", "haggle"], "every": [3.5, 8.0], "when": "work", "gain": 0.8, "idle": IDLE},
	# ---- leisure, learning and trade added since ----
	"wayang": {"shots": ["gong_small", "hand_drum", "hand_drum", "gong_small", "clapper"], "every": [1.6, 4.0], "when": "work"},
	"ikan_bakar": {"shots": ["sizzle", "sizzle", "tap", "coin"], "every": [2.5, 6.0], "when": "work"},
	"wakaf": {"loop": "amb_lap", "shots": ["chatter"], "every": [12.0, 28.0], "when": "day", "gain": 0.5},
	"padang": {"loop": "amb_chat", "shots": ["cheer", "clap", "laugh", "top_spin"], "every": [9.0, 20.0], "when": "day", "gain": 0.5},   # sports
	"sepak_raga": {"shots": ["laugh", "clap", "chatter"], "every": [10.0, 22.0], "when": "day", "gain": 0.5},
	"sasar": {"shots": ["bowstring", "fletch", "chatter"], "every": [9.0, 18.0], "when": "day", "gain": 0.5},
	"tepian": {"loop": "amb_lap", "shots": ["net_splash", "children_laugh", "water_plop", "splash_leap", "children_laugh"], "every": [8.0, 18.0], "when": "day", "gain": 0.55},
	"tukar": {"shots": ["coin", "tap", "tap", "haggle"], "every": [2.5, 6.0], "when": "work"},
	"akademi": {"shots": ["page", "abacus", "page", "drawer"], "every": [4.0, 9.0], "when": "work", "gain": 0.8},
	"rumah_pelawat": {"shots": ["page", "drawer", "page"], "every": [6.0, 12.0], "when": "work", "gain": 0.7},
	"semaian": {"shots": ["hoe", "plant", "plant", "rustle"], "every": [3.0, 7.0], "when": "work"},
	"pelabuhan": {"loop": "amb_lap", "shots": ["creak", "creak", "work_call", "work_call", "wave_wash", "sack_drop", "ship_horn_conch", "gull", "oar"], "every": [3.0, 7.0], "when": "work", "idle": LAP, "night": LAP},
	"tukang": {"loop": "amb_fire", "shots": ["hammer_anvil", "hammer_anvil", "hammer_anvil", "bellows", "quench"], "every": [1.5, 4.0], "when": "work", "idle": IDLE},
	"bangsal": {"shots": ["mallet", "mallet", "mallet", "chop", "tap", "creak", "work_call"], "every": [2.0, 5.0], "when": "work", "gain": 0.8, "idle": IDLE},
	"zirah": {"shots": ["fletch", "tap", "tap", "creak"], "every": [4.0, 9.0], "when": "work", "gain": 0.6, "idle": IDLE},
	"relau": {"loop": "amb_fire", "shots": ["bellows", "bellows", "ember_hiss", "tap", "clang"], "every": [3.0, 7.0], "when": "work", "gain": 0.8, "idle": IDLE},
	"busut": {"loop": "amb_fire", "shots": ["ember_hiss", "ember_hiss", "rustle", "creak"], "every": [4.0, 9.0], "when": "work", "gain": 0.7, "idle": IDLE, "night": {"loop": "amb_fire", "gain": 0.3}},
	"pondok_serat": {"shots": ["rustle", "rustle", "creak", "hum_tune"], "every": [5.0, 11.0], "when": "work", "gain": 0.7, "idle": IDLE},
	"tenun": {"shots": ["cloth", "cloth", "creak", "hum_tune", "chatter"], "every": [5.0, 11.0], "when": "work", "gain": 0.7, "idle": IDLE},
	"celup": {"loop": "amb_bubble", "shots": ["pour_water", "cloth", "water_plop", "hum_tune"], "every": [5.0, 11.0], "when": "work", "gain": 0.6, "idle": IDLE},
	"gerai_kain": {"shots": ["cloth", "cloth", "chatter", "haggle", "hum_tune"], "every": [6.0, 13.0], "when": "work", "gain": 0.6, "idle": IDLE},
	"lihing": {"loop": "amb_bubble", "shots": ["pour_water", "laugh", "cup", "hum_tune"], "every": [5.0, 11.0], "when": "work", "gain": 0.8, "idle": IDLE,
		"guests": {"loop": ["amb_bubble", "amb_chat"], "shots": ["cup", "cup", "laugh", "pour_water"], "every": [3.0, 7.0], "gain": 0.8}},
	"sinseh": {"loop": "amb_bubble", "shots": ["mortar", "mortar", "drawer", "pour_water", "scales"], "every": [4.0, 9.0], "when": "work", "gain": 0.8, "idle": IDLE},
	"chetti": {"shots": ["coin_count", "coin_count", "scales", "page", "abacus"], "every": [4.0, 9.0], "when": "work", "idle": IDLE},
	# ---- guard ----
	"gelanggang": {"shots": ["stamp", "stamp", "kiai", "kiai", "silat_drum"], "every": [2.0, 5.0], "when": "work"},
	"menara": {"loop": "amb_wind", "shots": ["creak", "flag_flap"], "every": [9.0, 20.0], "when": "day", "gain": 0.7, "night": {"loop": "amb_wind", "shots": ["clapper"], "every": [9.0, 18.0], "gain": 0.8}},
	"bomba": {"shots": ["bucket", "bucket", "pour_water", "footsteps", "creak"], "every": [6.0, 14.0], "when": "day", "gain": 0.8},
	# ---- the life of the town ----
	"tabib": {"loop": ["amb_bubble", "amb_murmur"], "shots": ["mortar", "pour_water"], "every": [6.0, 12.0], "when": "work", "gain": 0.6, "idle": IDLE},
	"hospital": {"loop": "amb_murmur", "shots": ["cloth", "cough", "footsteps", "pour_water"], "every": [7.0, 15.0], "when": "always", "gain": 0.45},
	# the school: the teacher gives a line and the class chants it back; with no teacher the children only play
	"sekolah": {"loop": "amb_class", "shots": ["chalk", "chalk", "footsteps"], "every": [9.0, 18.0], "when": "work",
		"idle": {"shots": ["children_laugh", "children_laugh", "top_spin", "hand_drum"], "every": [4.0, 9.0], "gain": 0.7}},
	# the eating house: people talking over their tea, and the kitchen behind them
	"warung": {"loop": "amb_chat", "shots": ["sizzle", "sizzle", "roti_slap", "pour_tea", "cup", "spoon_stir", "spoon_stir", "plates"], "every": [2.5, 6.0], "when": "work", "gain": 0.85, "idle": IDLE,
		"full": {"loop": "amb_chat", "shots": ["cup", "spoon_stir", "plates"], "every": [4.0, 9.0], "gain": 0.75},
		"guests": {"loop": "amb_chat", "shots": ["spoon_stir", "spoon_stir", "cup", "cup", "plates", "pour_tea", "sizzle", "roti_slap"], "every": [2.0, 5.0], "gain": 1.1}},
	"kedai_tuak": {"loop": "amb_feast", "shots": ["cup", "cup", "pour_water", "laugh", "laugh", "chatter"], "every": [3.0, 7.0], "when": "work", "gain": 0.7, "idle": IDLE},   # tavern
	"pasar": {"loop": "amb_crowd", "shots": ["vendor_call", "vendor_call", "sizzle", "coin_count", "laugh", "plates", "chatter", "haggle", "haggle"], "every": [2.5, 6.0], "when": "evening"},
	"balai": {"loop": "amb_murmur", "shots": ["footsteps", "broom", "chatter"], "every": [9.0, 20.0], "when": "day", "gain": 0.6,
		"guests": {"loop": "amb_crowd", "shots": ["drum_call", "gong_big", "clap", "cheer", "laugh"], "every": [7.0, 16.0], "gain": 0.8}},
	"taman": {"loop": "amb_trickle", "shots": ["bird_song", "bird_song", "bird_lone", "leaf_gust", "merbok", "water_plop"], "every": [4.0, 9.0], "when": "day", "gain": 0.8,
		"guests": {"loop": "amb_trickle", "shots": ["chatter", "children_laugh", "bird_song", "leaf_gust", "water_plop"], "every": [3.5, 8.0], "gain": 0.8}, "night": {"loop": "amb_trickle", "shots": ["frog"], "every": [9.0, 20.0], "gain": 0.6}},
	# ---- faith ----
	"masjid": {"loop": "amb_murmur", "shots": ["footsteps", "pour_water"], "every": [10.0, 22.0], "when": "day", "gain": 0.5, "dusk": {"loop": "amb_murmur", "shots": ["beduk"], "every": [14.0, 26.0], "gain": 0.9}},
	"tokong": {"loop": "amb_fire", "shots": ["wood_fish", "wood_fish", "bell_temple"], "every": [5.0, 11.0], "when": "day", "gain": 0.8},
	"kuil": {"loop": "amb_drone", "shots": ["handbell", "handbell", "conch"], "every": [6.0, 13.0], "when": "day", "gain": 0.8},
	"kaamatan": {"shots": ["gong_phrase", "pound", "pound"], "every": [5.0, 10.0], "when": "day"},
	"gawai": {"shots": ["gong_phrase", "gong_small", "gong_small", "hand_drum"], "every": [6.0, 12.0], "when": "day"},
	"kubur": GRAVES,
	"kubur_cina": GRAVES,
	"kubur_india": GRAVES,
	"kubur_kadazan": GRAVES,
	"kubur_iban": GRAVES,
	# ---- decorations: small voices that never take a working building's place ----
	"pelita": {"loop": "amb_fire", "shots": ["ember_hiss"], "every": [12.0, 28.0], "when": "night", "gain": 0.3},
	"lampu": {"loop": "amb_fire", "when": "night", "gain": 0.2},
	"unggun": {"loop": "amb_fire", "shots": ["ember_hiss", "ember_hiss", "chatter"], "every": [6.0, 14.0], "when": "always", "gain": 0.6},
	"rumah_api": {"loop": "amb_fire", "shots": ["ember_hiss", "flag_flap"], "every": [7.0, 16.0], "when": "always", "gain": 0.6},   # trophies (Cabaran): the beacon's fire basket
	"tempayan_naga": {"shots": ["gong_big"], "every": [40.0, 90.0], "when": "evening", "gain": 0.4},
	"kelapa": {"loop": "amb_leaves", "shots": ["leaf_gust"], "every": [10.0, 22.0], "when": "always", "gain": 0.4},
	"pokok": {"loop": "amb_leaves", "shots": ["leaf_gust", "bird_song"], "every": [10.0, 22.0], "when": "day", "gain": 0.4},
	"pokok_hujan": {"loop": "amb_leaves", "shots": ["leaf_gust", "bird_song", "bird_song", "cicada"], "every": [6.0, 14.0], "when": "day", "gain": 0.6, "night": {"loop": "amb_leaves", "gain": 0.35}},
	"bunga": {"loop": "amb_bees", "shots": ["bee_pass"], "every": [10.0, 22.0], "when": "day", "gain": 0.35},
	"kebun_mini": {"loop": "amb_bees", "shots": ["bee_pass", "rustle"], "every": [9.0, 20.0], "when": "day", "gain": 0.35},
	"kolam": {"loop": "amb_pond", "shots": ["water_plop", "water_plop", "fish_jump"], "every": [6.0, 14.0], "when": "day", "gain": 0.5, "night": POND_NIGHT},
	"kolam_teratai": {"loop": "amb_pond", "shots": ["water_plop", "water_plop", "fish_jump", "frog"], "every": [5.0, 12.0], "when": "day", "gain": 0.7, "night": POND_NIGHT},
	"taman_batu": {"loop": "amb_trickle", "shots": ["bird_lone", "water_plop"], "every": [9.0, 20.0], "when": "day", "gain": 0.5, "night": {"loop": "amb_trickle", "gain": 0.4}},
	"tiang_panji": {"shots": ["flag_flap"], "every": [5.0, 12.0], "when": "always", "gain": 0.5},
	"wau": {"shots": ["kite_hum", "kite_hum", "flag_flap"], "every": [7.0, 16.0], "when": "day", "gain": 0.6},
	"congkak": {"shots": ["congkak", "congkak", "chatter", "children_laugh"], "every": [5.0, 11.0], "when": "day", "gain": 0.6},
	"sangkar_merbok": {"shots": ["merbok"], "every": [6.0, 15.0], "when": "day", "gain": 0.7},
	"rumah_merpati": {"shots": ["pigeon"], "every": [5.0, 13.0], "when": "day", "gain": 0.7},
	"bangku": {"shots": ["chatter"], "every": [14.0, 32.0], "when": "day", "gain": 0.45},
	"gerai": {"shots": ["vendor_call", "coin_tin", "chatter", "plates", "haggle"], "every": [6.0, 14.0], "when": "day", "gain": 0.6},
	"kereta_lembu": {"shots": ["ox_bell", "ox_bell", "creak", "buffalo"], "every": [8.0, 18.0], "when": "day", "gain": 0.6},
	"perahu": {"shots": ["creak"], "every": [16.0, 34.0], "when": "always", "gain": 0.4},
	"gong_besar": {"shots": ["gong_big"], "every": [40.0, 90.0], "when": "day", "gain": 0.45},
	"datuk_kong": {"loop": "amb_fire", "shots": ["leaf_gust"], "every": [16.0, 34.0], "when": "night", "gain": 0.2},
	"beduk": {"shots": ["beduk"], "every": [40.0, 90.0], "when": "evening", "gain": 0.45},
	"kuil_kecil": {"shots": ["handbell"], "every": [24.0, 50.0], "when": "day", "gain": 0.4},
	"sininggazanak": {"loop": "amb_wind", "shots": ["leaf_gust"], "every": [16.0, 36.0], "when": "day", "gain": 0.3},
	"pandong": {"shots": ["gong_small"], "every": [34.0, 70.0], "when": "evening", "gain": 0.35},
	"pentas_kecil": {"shots": ["hand_drum", "hand_drum", "gong_small", "clap"], "every": [6.0, 14.0], "when": "evening", "gain": 0.6},
}

## Wildlife and weather that come and go: [sound, condition, min_s, max_s, gain, optionally [least, most, seconds
## between] for a short run of the same sound]. A condition is a 0..1 strength worked out in _scan(); nothing plays below 0.25.
const LIFE := [
	["rooster", "dawn_village", 9.0, 24.0, 0.5],
	["bird_song", "day_open", 8.0, 20.0, 0.45],
	["bird_lone", "day_mountain", 9.0, 22.0, 0.5],
	["owl", "night", 24.0, 60.0, 0.45],
	["owl", "night_mountain", 9.0, 22.0, 0.75],
	["gecko", "night", 14.0, 38.0, 0.4],
	["frog", "night_water", 6.0, 16.0, 0.4],
	["hornbill", "hornbill", 16.0, 44.0, 0.55],
	["monkey", "jungle_day", 30.0, 75.0, 0.4],
	["woodpecker", "jungle_day", 18.0, 46.0, 0.5],
	["cicada", "trees_day", 12.0, 30.0, 0.4],
	["leaf_gust", "trees", 9.0, 22.0, 0.45],
	["gull", "gulls", 8.0, 22.0, 0.45],
	["sea_eagle", "eagles", 12.0, 30.0, 0.5],
	["tiger_far", "tiger", 45.0, 120.0, 0.6],
	["wave_wash", "sea", 6.0, 15.0, 0.5],
	["kingfisher", "river_day", 14.0, 36.0, 0.5],
	["fish_jump", "calm_water", 9.0, 24.0, 0.5],
	["water_plop", "pond", 5.0, 14.0, 0.5],
	["grasshopper", "meadow", 7.0, 18.0, 0.4],
	["bee_pass", "meadow", 14.0, 36.0, 0.35],
	["merbok", "village_day", 16.0, 40.0, 0.4],
	# the kampung from a little way off: hens somewhere, and a mallet at work beyond the houses (a few strokes: see _runs)
	["hens", "village_far", 16.0, 40.0, 0.22],
	["mallet", "village_far", 24.0, 60.0, 0.2, [3, 6, 0.62]],
	# dusk: the last birds going to roost, the first frogs by the water, the hens going up
	["bird_lone", "dusk", 8.0, 20.0, 0.4],
	["frog", "dusk_water", 7.0, 18.0, 0.35],
	["hens", "dusk_village", 14.0, 34.0, 0.3],
]

## Per site (see Terrain.SITES for the order): how strong each kind of place is.
##   sea: surf on the beach   swell: open water   river / stream / lap: the voices of the main river
##   (a mountain stream babbles, big water laps at its banks)   jungle: the forest   wind: always in the air
##   palms: coconut palms along the sand   bamboo: stands of it at the forest's edge
const SITE_MIX := [
	{"sea": 0.85, "swell": 0.8, "river": 1.0, "stream": 0.15, "lap": 0.0, "jungle": 1.0, "wind": 0.0, "palms": 0.3, "bamboo": 0.35},
	{"sea": 0.8, "swell": 0.8, "river": 0.45, "stream": 0.9, "lap": 0.0, "jungle": 0.9, "wind": 0.45, "palms": 0.0, "bamboo": 0.45},
	{"sea": 1.0, "swell": 1.0, "river": 0.0, "stream": 0.0, "lap": 0.0, "jungle": 0.9, "wind": 0.1, "palms": 0.6, "bamboo": 0.0},
	{"sea": 0.5, "swell": 0.6, "river": 1.0, "stream": 0.0, "lap": 0.25, "jungle": 1.3, "wind": 0.0, "palms": 0.0, "bamboo": 0.3},
	{"sea": 0.5, "swell": 0.7, "river": 0.9, "stream": 0.0, "lap": 0.4, "jungle": 1.1, "wind": 0.0, "palms": 0.0, "bamboo": 0.3},
	{"sea": 0.5, "swell": 0.6, "river": 0.45, "stream": 0.9, "lap": 0.0, "jungle": 1.3, "wind": 0.1, "palms": 0.0, "bamboo": 0.3},    # Gua Niah: a stream out of a cave
	{"sea": 0.5, "swell": 0.6, "river": 0.8, "stream": 0.0, "lap": 0.7, "jungle": 1.2, "wind": 0.0, "palms": 0.1, "bamboo": 0.3},    # Sungai Kinabatangan
	{"sea": 0.5, "swell": 0.6, "river": 0.4, "stream": 0.9, "lap": 0.0, "jungle": 0.9, "wind": 0.5, "palms": 0.0, "bamboo": 0.4},    # Cameron Highlands: a cold stream, wind on the hills
	{"sea": 1.0, "swell": 1.0, "river": 0.0, "stream": 0.0, "lap": 0.0, "jungle": 0.5, "wind": 0.3, "palms": 1.0, "bamboo": 0.0},    # Pulau Redang: surf and palms
	{"sea": 0.5, "swell": 0.6, "river": 0.8, "stream": 0.0, "lap": 0.6, "jungle": 1.2, "wind": 0.0, "palms": 0.1, "bamboo": 0.3},    # Tasik Chini
	{"sea": 0.8, "swell": 0.8, "river": 0.9, "stream": 0.0, "lap": 0.4, "jungle": 0.9, "wind": 0.3, "palms": 0.3, "bamboo": 0.2},    # Lembah Bujang
	{"sea": 0.5, "swell": 0.6, "river": 0.45, "stream": 0.9, "lap": 0.3, "jungle": 1.1, "wind": 0.6, "palms": 0.0, "bamboo": 0.6},    # Banjaran Bengoh: wind over the gorges, a stream, a quiet lake
]
## How much the music gives way to each place bed at full weight (the rest: 0.3).
const PLACE_LEAD := {"sea": 1.0, "swell": 1.0, "river": 1.0, "stream": 1.0, "fall": 1.0, "pond": 0.8, "forest": 0.9, "jungle": 0.6, "leaves": 0.5, "kampung": 0.4}

class Layer:
	var p: AudioStreamPlayer
	var path := ""
	var w := 0.0
	var state := 0        # 0 not loaded, 1 loading, 2 ready, 3 missing
	var db := 0.0

class Track:
	var id := ""
	var p: AudioStreamPlayer
	var path := ""
	var vol := 0.0
	var state := 1        # 1 loading, 2 playing
	var db := 0.0

var sky: DaySky
var rig: Object = null            # CamRig: reads .target (Vector3) and .zoom (float)
var game: Object = null           # Game: reads .blds
var started := false
var auto_music := true
var auto_place := true
var auto_buildings := true
var auto_life := true
var vol_music := 1.0
var vol_world := 1.0
var vol_ui := 1.0
var loops_as_streams := false
var sitting_back := false         # TV mode: the watcher has sat back (also read from the parent's `moments.touring`)
var web_sample_budget := 560.0    # seconds of music and beds the web build may decode into memory (see WEB above, and web_budget)

var _rng := Luck.dice()            # its own luck: how soon a sound has been read must not change the kampung's
var _bed_rng := _dice_beside(_rng)   # and the beds' own: one begins when its file has been read, and that must not change which one-shots follow
var _cache := {}                  # file -> AudioStream (null when missing)
var _last := {}                   # name -> ticks of the last play
var _last_take := {}
var _warned := {}
var _ui: Array[AudioStreamPlayer] = []
var _ui_end: Array[int] = []
var _world: Array[AudioStreamPlayer2D] = []
var _world_end: Array[int] = []
var _world_gain: Array[float] = []
var _layers := {}                 # loop name -> Layer
var _targets := {}                # loop name -> wanted weight
var _scene := {}                  # set by hand
var _place := {}                  # from the terrain round the focus
var _bld_targets := {}
var _scene_fade := 1.5
var _scene_was := {}                # the hand-set layers before the last set_scene(): they fade out at its pace
var _voices := {}                 # Bld -> {"entry", "t", "g", "id", "pos"}
var _cond := {}
var _life_t: Array[float] = []
var _scan_t := 0.0
var _focus := Vector3(16.0, 0.0, 16.0)
var _zoom := 15.0
var _zt := 0.35
var _has_rig := false
var _tracks: Array[Track] = []
var _held := ""
var _auto_id := ""
var _auto_hold := 0.0
var _mus_fade := 2.0
var _bld_focus := 0.0
var _balai := 1.0
var _close := 1.0                 # how much of a place is heard at this zoom (FAR_GAIN .. 1)
var _village := 0.0               # how much the camera is among houses (0..1)
var _lead := 0.0                  # how much the place or building under the camera should lead the ear (0..1)
var _duck := 0.0                  # the same, followed slowly: the music steps back by this
var _sit := 0.0                   # 0..1: how far the watcher has sat back, followed slowly
var _runs: Array = []             # short runs of one sound still to come: [name, left / right, gain, seconds to the next, how many more, seconds between]
var _start_peak := 0.0            # the loudest level a bed or a track has begun at (checks: nothing may begin with a step)
var tracing := false              # checks: every one-shot that sounds is written down in `heard`
var heard: Array = []             # [name, file, left / right, level, pitch, milliseconds]
var _is_web := OS.has_feature("web")
var _sampled := 0.0               # seconds of music and beds decoded so far (web)
var _kept := {}                   # tracks of the day that have their place in the budget already
var _beds := 0.0                  # seconds of beds that have come
## Every track that has played, kept for good. A browser keeps the decoded sound of a track under the identity of
## the object it was played from and never lets go of it: a track loaded anew each evening would be decoded again
## (a long hitch) and leave another 27 MB behind every time it came back, day after day, until the page crawls.
var _music := {}                  # path -> AudioStream
var _as_stream := {}              # loop / music path -> streamed rather than sampled

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	# the beach at a river mouth in the rain with a feast on: whatever piles up is held under full scale
	# (on the web, sounds played as samples go round the bus effects: there the levels alone must do)
	var guarded := false
	for k in AudioServer.get_bus_effect_count(0):
		guarded = guarded or AudioServer.get_bus_effect(0, k) is AudioEffectHardLimiter
	if not guarded:
		var lim := AudioEffectHardLimiter.new()
		lim.ceiling_db = -0.6
		AudioServer.add_bus_effect(0, lim)
	if sky != null:
		sky.thunder.connect(_on_thunder)
	for k in UI_VOICES:
		var p := AudioStreamPlayer.new()
		add_child(p)
		_ui.append(p)
		_ui_end.append(0)
	var gs := float(ProjectSettings.get_setting("audio/general/2d_panning_strength", 0.5))
	for k in WORLD_VOICES:
		var p := AudioStreamPlayer2D.new()   # only used as a player with a left / right balance: see _emit
		p.max_distance = 1.0e7
		p.attenuation = 1.0
		p.area_mask = 0
		p.panning_strength = clampf(1.0 / maxf(gs, 0.01), 0.0, 3.0)
		add_child(p)
		_world.append(p)
		_world_end.append(0)
		_world_gain.append(0.0)
	for e: Array in LIFE:
		_life_t.append(_rng.randf_range(float(e[2]) * 0.3, float(e[3])))

## Sfx lives as long as the game, so this runs at quit: stop everything and give the mixer a moment to let
## go of it, or the engine reports "resources still in use at exit" for whatever was still sounding.
func _exit_tree() -> void:
	for c in get_children():
		if c.has_method("stop"):
			c.call("stop")
	OS.delay_msec(120)

## Browsers only allow sound after the first tap, so nothing plays until the player presses Play.
func start() -> void:
	if _is_web and not started:
		_web_setup()
	started = true
	_scan_t = 0.0
	levels()

## The two volume bars of Settings. Loudness is heard in ratios, so the bar's position is squared: half way is a quarter.
func levels() -> void:
	vol_world = Prefs.vol_sound * Prefs.vol_sound
	vol_ui = vol_world
	vol_music = Prefs.vol_music * Prefs.vol_music

## Call after Prefs.sound / Prefs.music or the volume bars change.
func apply() -> void:
	_scan_t = 0.0
	levels()
	if not Prefs.sound:
		for p in _ui:
			p.stop()
		for p in _world:
			p.stop()

# ---------- one-shots ----------

func _on_thunder(pan: float, gain: float) -> void:
	if auto_life:
		_emit("thunder", pan, gain * (1.0 - 0.35 * _zt))

func play(n: String, gain := 1.0) -> void:
	_emit(n, 0.0, gain)

func play_at(n: String, world_pos: Vector3, gain := 1.0) -> void:
	if not started or not Prefs.sound:
		return
	_read_rig()
	var gp := _hear(world_pos)
	if gp.x * gain > 0.004:
		_emit(n, gp.y, gain * gp.x)

func has_sound(n: String) -> bool:
	return SOUNDS.has(n)

## x = loudness (0..1), y = left / right (-1..1) of a spot in the world for the present view.
func _hear(pos: Vector3) -> Vector2:
	if not _has_rig:
		return Vector2(0.6, 0.0)
	var d := Vector3(pos.x - _focus.x, 0.0, pos.z - _focus.z)
	var reach := 3.0 + _zoom * 0.75           # about what is on screen
	var dist := d.length()
	if dist > reach * 2.6:
		return Vector2.ZERO
	var g := 1.0 / (1.0 + 1.5 * pow(dist / reach, 2.0))
	g *= lerpf(1.0, 0.15, smoothstep(0.15, 0.7, _zt))   # close by every stroke is clear; the whole island at once is a faint blend
	if Eyes.on:   # (out of one's own eyes: by the side it comes from, and softer the farther off)
		return Vector2(g, clampf(d.dot(CamRig.out(RIGHT)) / maxf(dist, 1.0), -1.0, 1.0) * 0.8)
	var vs := get_viewport().get_visible_rect().size
	var half_w := maxf(1.0, 0.5 * _zoom * maxf(1.0, vs.x / maxf(1.0, vs.y)))
	return Vector2(g, clampf(d.dot(CamRig.out(RIGHT)) / half_w, -1.0, 1.0))

func _read_rig() -> void:
	if rig == null or not is_instance_valid(rig):
		rig = null
		var par := get_parent()
		if par != null and par.get("rig") is Object:
			rig = par.get("rig")
	_has_rig = false
	if rig != null:
		var t = rig.get("target")
		var z = rig.get("zoom")
		if t is Vector3 and (z is float or z is int):
			_focus = t
			_zoom = float(z)
			# the ear is where the eye is: the middle of the picture and its real width (walking beside somebody
			# the view is aimed a little ahead of them and drawn nearer than the zoom says)
			var aim = rig.get("aim")
			var tight = rig.get("tight")
			if aim is Vector3 and not Eyes.on:
				_focus += Vector3(aim.x, 0.0, aim.z)
			if tight is float and tight > 0.0:
				_zoom *= tight
			_zt = clampf(inverse_lerp(CamRig.ZOOM_MIN, CamRig.ZOOM_MAX, _zoom), 0.0, 1.0)
			_has_rig = true
	if game == null or not is_instance_valid(game):
		game = null
		var par := get_parent()
		if par != null and par.get("game") is Object:
			game = par.get("game")

## Has the watcher sat back (TV mode)? Then the music of the day is softer and the place a little fuller.
func sitting() -> bool:
	if sitting_back:
		return true
	var par := get_parent()
	var mo = par.get("moments") if par != null else null
	return mo is Object and is_instance_valid(mo) and mo.get("touring") == true

## How many one-shots, buildings and beds may sound at once: fewer in the Saver setting.
func world_voices() -> int:
	return SAVER_WORLD if Prefs.low else WORLD_VOICES

func bld_voices() -> int:
	return SAVER_BLD if Prefs.low else BLD_VOICES

func bed_voices() -> int:
	return SAVER_BEDS if Prefs.low else BED_VOICES

## One throw of the sound's own dice (for a sound that should come only now and then): true with chance p.
func chance(p: float) -> bool:
	return _rng.randf() < p

func _stream(file: String) -> AudioStream:
	if _cache.has(file):
		return _cache[file]
	var path := DIR + file
	var s: AudioStream = null
	if ResourceLoader.exists(path):
		s = load(path) as AudioStream
	if s == null:
		push_warning("Sfx: missing sound file %s" % path)
	_cache[file] = s
	return s

func _emit(n: String, pan: float, gain: float) -> void:
	if not started or not Prefs.sound:
		return
	if not SOUNDS.has(n):
		if not _warned.has(n):
			_warned[n] = true
			push_warning("Sfx: unknown sound '%s'" % n)
		return
	var d: Array = SOUNDS[n]
	var now := Luck.ms()
	if now - int(_last.get(n, -100000)) < int(d[4]):
		return
	var is_ui := int(d[2]) == 0
	var lin := gain * db_to_linear(float(d[3])) * (vol_ui if is_ui else vol_world)
	if lin < 0.003:
		return
	var takes := int(d[0])
	var file := n
	if takes > 1:
		var k := _rng.randi() % takes
		if k == int(_last_take.get(n, -1)):
			k = (k + 1) % takes
		_last_take[n] = k
		file += str(k + 1)
	var s := _stream(file + (".ogg" if int(d[1]) == 1 else ".wav"))
	if s == null:
		return
	var spread := float(d[5])
	var pitch := _rng.randf_range(1.0 - spread, 1.0 + spread) if spread > 0.0 else 1.0
	lin *= _rng.randf_range(0.85, 1.0) if spread > 0.0 else 1.0
	var ms := int(s.get_length() / pitch * 1000.0) + 30
	if is_ui:
		var slot := -1
		var oldest := 0
		for i in UI_VOICES:
			if _ui_end[i] <= now:
				slot = i
				break
			if _ui_end[i] < _ui_end[oldest]:
				oldest = i
		if slot < 0:
			slot = oldest      # interface sounds are never dropped: the one nearest its end gives way
		_last[n] = now
		if tracing:
			heard.append([n, file, 0.0, snappedf(lin, 0.0001), snappedf(pitch, 0.0001), now])
		var p := _ui[slot]
		p.stream = s
		p.pitch_scale = pitch
		p.volume_db = linear_to_db(lin)
		p.play()
		_ui_end[slot] = now + ms
		return
	var slot := -1
	var weakest := 0
	for i in world_voices():
		if _world_end[i] <= now:
			slot = i
			break
		if _world_gain[i] < _world_gain[weakest]:
			weakest = i
	if slot < 0:
		if lin < _world_gain[weakest] * 1.4:
			return             # all busy with louder things
		slot = weakest
	_last[n] = now
	if tracing:
		heard.append([n, file, snappedf(pan, 0.001), snappedf(lin, 0.0001), snappedf(pitch, 0.0001), now])
	var w := _world[slot]
	var vp := get_viewport()
	var vs := vp.get_visible_rect().size
	var full: Transform2D = vp.global_canvas_transform * vp.canvas_transform
	# AudioStreamPlayer2D takes its balance from where it sits on screen: half a screen off centre = hard over
	w.position = full.affine_inverse() * (vs * 0.5 + Vector2(clampf(pan, -1.0, 1.0) * PAN_WIDTH * vs.x, 0.0))
	w.stream = s
	w.pitch_scale = pitch
	w.volume_db = minf(linear_to_db(lin) + 6.0, 12.0)   # +6: a centred 2D player gives each side half
	w.play()
	_world_end[slot] = now + ms
	_world_gain[slot] = lin

# ---------- music ----------

func set_music(id: String, fade := 2.0) -> void:
	if id == "":
		clear_music(fade)
		return
	if not MUSIC.has(id):
		if not _warned.has("music:" + id):
			_warned["music:" + id] = true
			push_warning("Sfx: unknown music '%s'" % id)
		return
	_held = id
	_mus_fade = maxf(0.05, fade)

func clear_music(fade := 3.0) -> void:
	_held = ""
	_auto_hold = 0.0
	_mus_fade = maxf(0.05, fade)

## The track that should be playing now ("" = none).
func music_id() -> String:
	if not started or not Prefs.music:
		return ""
	if _held != "":
		return _held
	return _auto_id if auto_music else ""

## How many seconds into its piece that track is, as it is heard; -1 when it does not play. (Taboh: hands that keep time.)
func at_second(id: String) -> float:
	for tr in _tracks:
		if tr.id == id and tr.state == 2 and tr.vol > 0.05 and tr.p.playing:
			return tr.p.get_playback_position() + AudioServer.get_time_since_last_mix()
	return -1.0

func _music_file(id: String) -> String:
	return (id if id.begins_with("fest_") else "music_" + id) + ".ogg"

func _auto_pick() -> String:
	if sky == null:
		return "day"
	if sky.t >= 0.66 or sky.t < 0.02:
		return "night"
	return "evening" if sky.t >= 0.45 else "day"

func _music_step(dt: float) -> void:
	_auto_hold -= dt
	var pick := _auto_pick()
	if pick != _auto_id and (_auto_hold <= 0.0 or _auto_id == ""):
		_auto_id = pick
		_auto_hold = 45.0      # at high game speed the hours fly: do not chop the music up
		if _held == "":
			_mus_fade = 4.0
	var want := music_id()
	var cur: Track = null
	for tr in _tracks:
		if tr.id == want:
			cur = tr
	if cur == null and want != "":
		cur = Track.new()
		cur.id = want
		cur.path = DIR + _music_file(want)
		cur.db = float(MUSIC[want])
		if _music.has(cur.path) or (ResourceLoader.exists(cur.path) and ResourceLoader.load_threaded_request(cur.path) == OK):
			_tracks.append(cur)
		else:
			if not _warned.has(cur.path):
				_warned[cur.path] = true
				push_warning("Sfx: missing music file %s" % cur.path)
			cur = null
	if cur != null and cur.state == 1:
		var st := ResourceLoader.THREAD_LOAD_LOADED if _music.has(cur.path) else _arrived(cur.path)
		if st == ResourceLoader.THREAD_LOAD_LOADED:
			var s: AudioStream = _music[cur.path] if _music.has(cur.path) else ResourceLoader.load_threaded_get(cur.path) as AudioStream
			if s is AudioStreamOggVorbis:
				(s as AudioStreamOggVorbis).loop = true
			_music[cur.path] = s   # see _music: the same track must come back as the same object
			cur.p = _loop_player(s, cur.path)
			cur.p.volume_db = -80.0
			cur.p.play()
			cur.state = 2
			_start_peak = maxf(_start_peak, db_to_linear(-80.0))
		elif st != ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			_tracks.erase(cur)
			cur = null
	var arrived := cur != null and cur.state == 2
	_duck = move_toward(_duck, _lead, dt * 0.35)      # a camera passing over the river does not pump the music
	var gain := vol_music * _balai * (1.0 - DUCK * _duck * (0.45 if _held.begins_with("fest_") else 1.0))
	if not _held.begins_with("fest_"):
		gain *= lerpf(1.0, SIT_MUSIC, _sit)   # sitting back, the place is what is listened to
	var step := dt / _mus_fade
	for i in range(_tracks.size() - 1, -1, -1):
		var tr := _tracks[i]
		if tr.state != 2:
			if tr != cur:
				_tracks.remove_at(i)   # asked for and dropped again before it arrived
			continue
		if tr == cur:
			tr.vol = minf(1.0, tr.vol + step)
		elif arrived or want == "":
			tr.vol -= step              # the old track holds until the new one is ready to come in
			if tr.vol <= 0.0:
				tr.p.stop()
				tr.p.queue_free()
				_tracks.remove_at(i)
				continue
		_loud(tr.p, linear_to_db(maxf(1.0e-4, sin(tr.vol * PI * 0.5) * gain)) + MUSIC_DB + tr.db)

const SAME_DB := 0.1          # a loop this near to as loud as it should be is left alone
var set_loud := 0              # how often a sounding loop was made louder or softer (checks)

## Makes a sounding loop as loud as it should be; one that is so already is left alone. Every setting, also of the
## same loudness, gives the engine a new list of loudnesses and throws the old one away two pictures later, whether or
## not the thread that mixes the sound is still reading it: set in every picture, a machine with too much to do could
## lose the whole game over it (it once ended the check "sound" like that).
func _loud(p: AudioStreamPlayer, db: float) -> void:
	if absf(p.volume_db - db) > SAME_DB:
		p.volume_db = db
		set_loud += 1

## How far the reading of a file has got. (At a check's own pace it is waited for: otherwise the machine's would decide.)
static func _arrived(path: String) -> int:
	return ResourceLoader.THREAD_LOAD_LOADED if Luck.steady > 0.0 else ResourceLoader.load_threaded_get_status(path)

func _loop_player(s: AudioStream, path: String) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	if not _as_stream.has(path):
		_as_stream[path] = loops_as_streams or (_is_web and not _fits(path, s.get_length()))
		if _is_web and not _as_stream[path]:
			_sampled += s.get_length()
	if _as_stream[path]:
		p.playback_type = AudioServer.PLAYBACK_TYPE_STREAM
	p.stream = s
	add_child(p)
	return p

const DAILY := ["music_day.ogg", "music_evening.ogg", "music_night.ogg"]
const DAILY_LEN := 80.0           # seconds kept free for each of them until it has come
const BEDS_LEN := 760.0           # and for all the beds together (they are 752 s)

## Whether a track or a bed still fits in memory as a sample (web). The music of the day and the beds are heard
## all the time, so what they will need is kept free: a festival that happens to come first cannot push them into
## a stream. First the day's music, then the beds, then the music of the festivals and of the sampan.
func _fits(path: String, secs: float) -> bool:
	var file := path.get_file()
	var bed := file.begins_with("amb_")
	if file in DAILY:
		_kept[file] = true
	var held := 0.0
	for d: String in DAILY:
		if not _kept.has(d):
			held += DAILY_LEN
	if bed:
		_beds += secs
	elif not (file in DAILY):
		held += maxf(0.0, BEDS_LEN - _beds)
	return _sampled + secs + held <= web_sample_budget

## How many seconds of music and beds a browser may keep decoded: everything there is on a computer or a
## device that says it has memory to spare (all the music and beds are about 1670 s, 585 MB, and only a
## whole year of festivals brings them all), less on a phone or tablet, where a tab that grows too big is closed.
## mem: navigator.deviceMemory in GB (0 = the browser does not say).
static func web_budget(mem: float, desktop: bool) -> float:
	if mem >= 8.0 or (desktop and mem <= 0.0):
		return 1.0e9
	if mem >= 4.0 or desktop:
		return 1000.0    # the day and every bed; festival music streams
	return 560.0         # the day and the beds that come first (not quite half of them); the others stream

func _web_setup() -> void:
	var mem := 0.0
	var got: Variant = JavaScriptBridge.eval("navigator.deviceMemory || 0", true)
	if got is float or got is int:
		mem = float(got)
	web_sample_budget = web_budget(mem, OS.has_feature("web_windows") or OS.has_feature("web_macos") or OS.has_feature("web_linuxbsd"))

# ---------- soundscape ----------

func set_scene(weights: Dictionary, fade := 1.5) -> void:
	_scene_was = _scene.duplicate()
	_scene.clear()
	for k in weights:
		var n := String(k)
		if not n.begins_with("amb_"):
			n = "amb_" + n
		if LOOPS.has(n):
			_scene[n] = clampf(float(weights[k]), 0.0, 1.5)
		elif not _warned.has(n):
			_warned[n] = true
			push_warning("Sfx: unknown ambience '%s'" % n)
	_scene_fade = maxf(0.05, fade)
	_scan_t = 0.0

## The surf rises and falls a little with the waves on the sand near the camera, where the place has any (the clock
## of shaders/shore.gdshaderinc, as near as a script can tell it: the same pace and place, not the very same instant).
func _wave_swell() -> float:
	var w := float(Terrain.site().get("waves", 0.0))
	if w <= 0.0 or not _has_rig:
		return 1.0
	var u := fposmod(Luck.ms() / 6400.0 + 0.33 * sin(_focus.x * 0.13 + _focus.z * 0.05) + 0.27 * sin(_focus.z * 0.11 - _focus.x * 0.07 + 2.0), 1.0)
	return 1.0 + w * (0.3 * smoothstep(0.3, 0.56, u) * smoothstep(0.95, 0.6, u) - 0.1)   # loudest as it breaks and runs up

## 1 at a thing, falling to 0 at `reach` tiles from it.
func _near(dist: float, reach: float) -> float:
	return smoothstep(reach, reach * 0.2, dist)

## What kind of place a spot on the map is, from Terrain's static helpers: _place gets a 0..1 weight for each
## of sea, swell, river, stream, lap, fall, pond, jungle, forest, bamboo, leaves, meadow, wind (keys as in place()).
## (terrain is not needed - the helpers are static - but is accepted so callers can pass theirs.)
func auto_scene(focus: Vector3, _terrain: Object = null) -> void:
	var mix: Dictionary = SITE_MIX[clampi(Terrain.site_id, 0, SITE_MIX.size() - 1)]
	var x := focus.x
	var z := focus.z
	var reach := 2.5 + _zoom * 0.5          # how far the ear carries: about half of what is on screen
	_close = lerpf(FAR_GAIN, 1.0, smoothstep(FAR_ZOOM, NEAR_ZOOM, _zoom))
	# the sea: surf where it meets the sand, open water beyond
	var sh := Terrain.shore(x, z)
	var swell := smoothstep(0.5, 4.0, -sh)
	var surf := _near(absf(sh), reach) * (1.0 - 0.5 * swell)
	# running water
	var fall := _near(maxf(minf(Terrain.fall_at().distance_to(Vector2(x, z)), Gorge.fall_at().distance_to(Vector2(x, z))) - 1.0, 0.0), reach * 1.2)
	var river := _near(maxf(Terrain.river_dist(x, z), 0.0), reach) * smoothstep(-1.5, 2.0, sh) * (1.0 - 0.6 * fall)
	var brook := _near(maxf(Terrain.brook_dist(x, z), 0.0), reach)
	for r: Vector3 in Terrain.rapids():
		brook = maxf(brook, r.z * _near(Vector2(x - r.x, z - r.y).length(), reach * 0.8))
	var pond := _near(maxf(Terrain.pond_dist(x, z), 0.0), reach * 0.7)
	# trees (none of them stand in the sea)
	var land := smoothstep(-0.5, 1.5, sh)
	var wood := Terrain.forest(x, z, true)
	var deep := smoothstep(1.5, 5.0, wood) * land
	var edge := _near(maxf(-wood, 0.0), reach * 0.8) * (1.0 - 0.75 * deep) * land
	var uncut := _jungle_near(x, z)   # the jungle a new kampung begins in, as much of it as still stands here
	deep = maxf(deep, smoothstep(0.6, 0.95, uncut) * land)
	edge = maxf(edge, smoothstep(0.1, 0.5, uncut) * (1.0 - 0.75 * deep) * land)
	var grove := _near(maxf(-Terrain.grove(x, z), 0.0), reach * 0.6) * land
	var high := smoothstep(0.4, 3.0, Terrain.hill(x, z))
	# open country is what is left when nothing else is near
	var busy := maxf(maxf(maxf(_village, _bld_focus), high), maxf(maxf(surf, swell), maxf(maxf(river, brook), maxf(fall, pond))))
	busy = maxf(busy, maxf(maxf(edge, deep), grove))
	var p := {
		"sea": surf * float(mix["sea"]), "swell": swell * float(mix["swell"]),
		"river": river * float(mix["river"]), "stream": maxf(river * float(mix["stream"]), brook),
		"fall": fall, "pond": pond,
		"jungle": minf(1.0, edge * float(mix["jungle"])), "forest": deep * minf(1.0, float(mix["jungle"])),
		"leaves": maxf(grove * (1.0 - deep), float(mix["palms"]) * surf * land),
		"meadow": (1.0 - smoothstep(0.15, 0.7, busy)) * land,
	}
	# a river mouth, a pool under the falls at the forest's edge: many things at once must not pile up
	var power := 0.0
	for n: String in p:
		power += float(p[n]) * float(p[n])
	var k := _close * (sqrt(PLACE_SUM / power) if power > PLACE_SUM else 1.0)
	_lead = 0.0
	for n: String in p:
		p[n] = float(p[n]) * k
		_lead = maxf(_lead, float(p[n]) * float(PLACE_LEAD.get(n, 0.3)))
	p["lap"] = float(p["river"]) * float(mix["lap"])
	p["bamboo"] = float(p["jungle"]) * float(mix["bamboo"])
	p["wind"] = minf(1.0, float(mix["wind"]) + 0.5 * high) * lerpf(0.6, 1.0, _close) * (1.0 - 0.6 * deep)   # under the canopy the air is still
	_place = p

## How much of the ground round a spot is still jungle (0..1), by the tiles as they are now: what has been cleared
## sounds of open country.
func _jungle_near(x: float, z: float) -> float:
	var t: Terrain = game.get("terrain") if game != null else null
	if t == null:
		return 0.0
	var n := 0
	var of := 0
	for dj in range(-3, 4):
		for di in range(-3, 4):
			if di * di + dj * dj > 10:
				continue
			of += 1
			if t.tile(int(x) + di, int(z) + dj) == Terrain.JUNGLE:
				n += 1
	return float(n) / of

## The weights auto_scene found for the spot under the camera (0..1 each), and "kampung" for the houses round it.
func place() -> Dictionary:
	var out := _place.duplicate()
	out["kampung"] = _village * _close
	return out

func _scan() -> void:
	_read_rig()
	var on := started and Prefs.sound
	var t := sky.t if sky != null else 0.25
	var night := sky.night if sky != null else 0.0
	var rain := sky.rain_strength if sky != null else 0.0
	var air := clampf(0.55 + 1.3 * (sky.wind_power if sky != null else 0.3), 0.6, 1.4)   # a still day or a breezy one
	var dry := 1.0 - 0.82 * rain
	var dawn := 0.0
	if t > 0.9 or t < 0.25:
		dawn = smoothstep(0.93, 1.0, t) if t > 0.5 else 1.0 - smoothstep(0.1, 0.22, t)
	var dayw := clampf(1.0 - night * 1.5, 0.0, 1.0)
	var nightw := smoothstep(0.35, 0.8, night)
	var heat := smoothstep(0.26, 0.31, t) * (1.0 - smoothstep(0.4, 0.46, t)) * dayw * (1.0 - smoothstep(0.05, 0.3, rain))   # the hot hours after noon (in rain no cicada sings)
	var dusk := smoothstep(0.42, 0.48, t) * (1.0 - smoothstep(0.54, 0.62, t)) * dry         # the sun going down
	_scan_buildings()                    # first: the houses round the camera are part of the place
	_lead = 0.0
	if auto_place and _has_rig:
		auto_scene(_focus)
	elif auto_place:
		_place = {}
	var sea := float(_place.get("sea", 0.0))
	var swell := float(_place.get("swell", 0.0))
	var river := float(_place.get("river", 0.0))
	var stream := float(_place.get("stream", 0.0))
	var pond := float(_place.get("pond", 0.0))
	var jungle := float(_place.get("jungle", 0.0))
	var forest := float(_place.get("forest", 0.0))
	var leaves := float(_place.get("leaves", 0.0))
	var meadow := float(_place.get("meadow", 0.0)) * dayw * dry
	var kampung := _village * _close * (1.0 - nightw) * dry
	var trees := maxf(maxf(jungle, forest), leaves)
	_lead = maxf(maxf(_lead, kampung * float(PLACE_LEAD["kampung"])), 0.9 * _bld_focus)
	var site := clampi(Terrain.site_id, 0, 4)
	_targets.clear()
	_targets["amb_dawn"] = dawn * dry
	_targets["amb_day"] = dayw * (1.0 - 0.6 * dawn) * 0.8 * dry * (1.0 - 0.5 * maxf(maxf(sea, swell), forest))   # the forest has birds of its own
	_targets["amb_night"] = nightw * (1.0 - 0.6 * rain) * (1.0 + 0.3 * trees)
	# rain sounds of what it falls on: thatch among the houses, leaves under the trees, and the open rain between
	var roofs := _village * _close
	var boughs := minf(1.0, maxf(trees, 0.0))
	_targets["amb_rain"] = rain * (1.0 - 0.45 * maxf(roofs, boughs))
	_targets["amb_thatch"] = rain * roofs
	_targets["amb_canopy"] = rain * boughs * (1.0 - 0.5 * roofs)
	_targets["amb_cicada"] = heat * minf(1.0, maxf(maxf(jungle, forest), 0.6 * leaves))   # cicadas in the heat of the afternoon, where trees stand
	_targets["amb_sea"] = sea * _wave_swell()
	_targets["amb_swell"] = swell
	_targets["amb_river"] = river
	_targets["amb_stream"] = stream
	_targets["amb_lap"] = float(_place.get("lap", 0.0))
	_targets["amb_fall"] = float(_place.get("fall", 0.0))
	_targets["amb_pond"] = pond * (1.0 - 0.7 * rain)
	_targets["amb_jungle"] = jungle * (0.2 + 0.8 * dayw) * dry      # (its far calls are the day's: by night only a breath of it)
	_targets["amb_bamboo"] = minf(1.0, float(_place.get("bamboo", 0.0)) * air)
	_targets["amb_forest"] = forest * (0.35 + 0.65 * dayw) * dry
	_targets["amb_leaves"] = minf(1.0, leaves * air)
	_targets["amb_meadow"] = minf(1.0, meadow * air)
	_targets["amb_kampung"] = kampung
	_targets["amb_wind"] = maxf(minf(1.0, float(_place.get("wind", 0.0)) * air), 0.76 * rain * rain)
	_cond = {
		"dawn_village": dawn * (1.0 - trees) * dry,
		"day_open": dayw * (1.0 - 0.5 * maxf(sea, swell)) * dry * 0.8,
		"day_mountain": (dayw * dry) if site == 1 else 0.0,
		"night": nightw * dry,
		"night_mountain": (nightw * dry) if site == 1 else 0.0,
		"night_water": nightw * maxf(maxf(river, pond), 0.4 * sea),
		"jungle_day": maxf(jungle, forest) * dayw * dry,
		"trees_day": trees * dayw * dry,
		"trees": trees * minf(1.0, air),
		"hornbill": maxf(jungle, forest) * dayw * dry * float([0.7, 0.7, 0.7, 1.0, 1.3][site]),
		"gulls": maxf(sea, 0.7 * swell) * dayw * dry * float([1.0, 0.3, 0.5, 0.3, 0.3][site]),
		"eagles": (maxf(sea, swell) * dayw * dry) if site == 2 else 0.0,
		"tiger": (nightw * (0.4 + 0.6 * maxf(jungle, forest))) if site == 3 else 0.0,
		"sea": sea,
		"river_day": maxf(river, stream) * dayw * dry,
		"calm_water": maxf(maxf(0.8 * river, pond), 0.6 * swell) * (1.0 - 0.7 * rain),
		"pond": pond * (1.0 - 0.7 * rain),
		"meadow": meadow,
		"village_day": kampung * dayw,
		"village_far": kampung * dayw * (1.0 - _bld_focus),      # (close to a workshop its own strokes are heard instead)
		"dusk": dusk * (1.0 - 0.5 * maxf(sea, swell)),
		"dusk_water": dusk * maxf(maxf(river, pond), 0.4 * sea),
		"dusk_village": dusk * _village * _close,
	}
	if not on:
		_lead = 0.0
	for n: String in _bld_targets:
		_targets[n] = maxf(float(_targets.get(n, 0.0)), float(_bld_targets[n]))
	for n: String in _scene:
		_targets[n] = maxf(float(_targets.get(n, 0.0)), float(_scene[n]))
	_few_beds()
	for n: String in _targets:
		if not on:
			_targets[n] = 0.0
		elif float(_targets[n]) > 0.004 and not _layers.has(n) and LOOPS.has(n):
			var l := Layer.new()
			l.path = DIR + n + ".ogg"
			l.db = float(LOOPS[n])
			_layers[n] = l

## Never more beds than the ear can tell apart, nor than a small phone can mix: the faintest are not asked for
## (one that is sounding already fades out; it is never cut). A bed set by hand and one already heard hold their place.
func _few_beds() -> void:
	var want := SAVER_WANT if Prefs.low else BED_WANT
	var order: Array = []
	for n: String in _targets:
		var w := float(_targets[n])
		if w > 0.004 and LOOPS.has(n):
			var l: Layer = _layers.get(n)
			order.append([w * db_to_linear(float(LOOPS[n])) * (1.3 if l != null and l.w > 0.002 else 1.0) * (4.0 if _scene.has(n) else 1.0), n])
	if order.size() <= want:
		return
	order.sort_custom(func(a: Array, c: Array) -> bool: return float(a[0]) > float(c[0]) or (float(a[0]) == float(c[0]) and String(a[1]) < String(c[1])))
	for k in range(want, order.size()):
		_targets[order[k][1]] = 0.0

func _bld_center(b: Object) -> Vector3:
	var i := float(b.get("i"))
	var j := float(b.get("j"))
	if b.has_method("w") and b.has_method("d"):
		return Vector3(i + float(b.call("w")) * 0.5, 0.0, j + float(b.call("d")) * 0.5)
	return Vector3(i + 1.0, 0.0, j + 1.0)

## How many visitors sit at a building (Bld.guests, kept by Agents).
func _guests(b: Object) -> int:
	var list = b.get("guests")
	var n := 0
	if list is Array:
		for u in list:
			if u != null and is_instance_valid(u):
				n += 1
	return n

## Which of a building's voices fits what it is doing now ({} = silent).
func _bld_entry(b: Object) -> Dictionary:
	var e: Dictionary = BUILDING_SOUNDS[b.get("id")]
	var t := sky.t if sky != null else 0.25
	var night := sky != null and sky.night > 0.6
	if e.has("guests") and _guests(b) > 0:
		return e["guests"]
	var reason = b.get("idle_reason")
	var known := reason is String
	var slots = b.get("slots")
	var staffed: bool = slots is int and slots > 0
	var working := true
	if known:
		working = reason == ""
		if reason in ["stock_full", "store_full"] and e.has("full"):
			return e["full"]             # the counter is full: nothing is cooked, but the tables are not empty
		if reason in ["no_worker", "no_input", "stock_full", "store_full", "no_tree"]:
			return e.get("idle", {})
	else:
		if staffed:
			working = int(b.get("workers")) > 0
		working = working and not night      # no idle_reason to go by: take it that the hands sleep at night
	if e.has("dusk") and t > 0.44 and t < 0.6:
		return e["dusk"]
	var ok := true
	match String(e.get("when", "always")):
		"work":
			ok = working
		"day":
			ok = not night
		"night":
			ok = night
		"evening":
			ok = working if (known and staffed) else (t > 0.42 and t < 0.66)   # a place with no staff of its own goes by the clock
	if ok:
		return e
	if night and e.has("night"):
		return e["night"]
	return {}

func _scan_buildings() -> void:
	_bld_targets.clear()
	_bld_focus = 0.0
	_balai = 1.0
	_village = 0.0
	var blds = game.get("blds") if game != null else null
	if not _has_rig or not (blds is Array) or not started or not Prefs.sound:
		_voices.clear()
		return
	var zg := 1.0 - smoothstep(0.3, 0.58, _zt)      # with the whole land on the screen, buildings have melted into the bed
	var reach := 2.5 + _zoom * 0.45
	var best: Array = []
	var houses := 0.0
	for b in blds:
		if not (b is Object):
			continue
		var id = b.get("id")
		var def: Dictionary = D.B.get(id, {})
		var c := _bld_center(b)
		var dist := Vector2(c.x - _focus.x, c.z - _focus.z).length()
		if id == "balai" and _held.begins_with("fest_"):
			_balai = lerpf(0.88, 1.0, smoothstep(20.0, 4.0, dist))   # a feast is heard all over the kampung, a little fuller by the hall
		if dist > reach:
			continue
		if def.has("pop") or def.has("workers") or def.has("serve") or def.has("faith"):
			houses += _near(dist, reach)       # somewhere people live or work
		if zg <= 0.01 or not auto_buildings or not BUILDING_SOUNDS.has(id):
			continue
		var entry := _bld_entry(b)
		if entry.is_empty():
			continue                 # silent just now: it takes no one's place
		var g := zg * smoothstep(reach, reach * 0.25, dist)
		# one already heard holds its place; a quiet voice (a lamp, a palm) gives way to a full one
		best.append([g * float(entry.get("gain", 1.0)) * (1.25 if _voices.has(b) else 1.0), g, b, c, entry])
	_village = clampf(houses / 3.0, 0.0, 1.0)
	best.sort_custom(func(a: Array, c: Array) -> bool: return float(a[0]) > float(c[0]))
	var keep := {}
	for k in mini(best.size(), bld_voices()):
		var b: Object = best[k][2]
		var entry: Dictionary = best[k][4]
		keep[b] = true
		var g := float(best[k][1]) * float(entry.get("gain", 1.0))
		var v: Dictionary = _voices.get(b, {})
		if v.is_empty() or not is_same(v["entry"], entry):
			var every: Array = entry.get("every", [4.0, 9.0])
			v = {"entry": entry, "t": _rng.randf_range(0.15, 0.6) * float(every[0]), "id": b.get("id")}
			_voices[b] = v
		v["g"] = g
		v["pos"] = best[k][3]
		_bld_focus = maxf(_bld_focus, minf(1.0, g))
		var loops = entry.get("loop", "")
		for l: String in (loops if loops is Array else [loops]):
			if l != "":
				_bld_targets[l] = maxf(float(_bld_targets.get(l, 0.0)), g)
	for b in _voices.keys():
		if not keep.has(b):
			_voices.erase(b)

## What is sounding: [{"id", "gain", "loop", "shots"}] for the building voices.
func voices() -> Array:
	var out := []
	for b in _voices:
		var v: Dictionary = _voices[b]
		out.append({"id": v["id"], "gain": v["g"], "loop": v["entry"].get("loop", ""), "shots": v["entry"].get("shots", [])})
	return out

## Loop name -> present weight (0..1) of every bed that is loaded.
func layers() -> Dictionary:
	var out := {}
	for n: String in _layers:
		out[n] = (_layers[n] as Layer).w
	return out

## What the mixer is putting out now, read back from the players themselves (checks and debugging):
##   "beds": loop -> level (linear, as the player has it)   "music": id -> level   "shots", "ui": one-shots sounding
##   "bed_voices", "music_voices"   "voices": all of them   "start": the loudest level a bed or track has begun at
func mix() -> Dictionary:
	var beds := {}
	for n: String in _layers:
		var l: Layer = _layers[n]
		if l.state == 2 and l.p.playing:
			beds[n] = db_to_linear(l.p.volume_db)
	var music := {}
	for tr in _tracks:
		if tr.state == 2 and tr.p.playing:
			music[tr.id] = db_to_linear(tr.p.volume_db)
	var now := Luck.ms()
	var shots := 0
	for i in WORLD_VOICES:
		if _world_end[i] > now:
			shots += 1
	var ui := 0
	for i in UI_VOICES:
		if _ui_end[i] > now:
			ui += 1
	return {"beds": beds, "music": music, "shots": shots, "ui": ui, "bed_voices": beds.size(), "music_voices": music.size(),
		"voices": beds.size() + music.size() + shots + ui, "start": _start_peak}

## A second die that goes with the first (the kampung's own count of dice stays as it is).
static func _dice_beside(first: RandomNumberGenerator) -> RandomNumberGenerator:
	var r := RandomNumberGenerator.new()
	r.seed = hash([first.seed, "beds"])
	return r

func _layer_step(dt: float) -> void:
	var amb := AMB_DB + linear_to_db(maxf(1.0e-4, vol_world * lerpf(1.0, SIT_BEDS, _sit)))
	var sounding := 0
	for n: String in _layers:
		var q: Layer = _layers[n]
		if q.state == 2 and q.p.playing:
			sounding += 1
	for n: String in _layers:
		var l: Layer = _layers[n]
		var target := float(_targets.get(n, 0.0))
		if l.state == 0 and target > 0.004:
			l.state = 1 if (ResourceLoader.exists(l.path) and ResourceLoader.load_threaded_request(l.path) == OK) else 3
			if l.state == 3:
				push_warning("Sfx: missing ambience file %s" % l.path)
		if l.state == 1:
			var st := _arrived(l.path)
			if st == ResourceLoader.THREAD_LOAD_LOADED:
				var s := ResourceLoader.load_threaded_get(l.path) as AudioStream
				if s is AudioStreamOggVorbis:
					(s as AudioStreamOggVorbis).loop = true
				l.p = _loop_player(s, l.path)
				l.state = 2
			elif st != ResourceLoader.THREAD_LOAD_IN_PROGRESS:
				l.state = 3
		if l.state != 2:
			continue
		var fade := _scene_fade if (_scene.has(n) or _scene_was.has(n)) else LAYER_FADE
		l.w = move_toward(l.w, target, dt / fade * maxf(0.3, absf(target - l.w) + 0.2))
		if is_equal_approx(l.w, target):
			_scene_was.erase(n)
		if l.w > 0.002:
			if not l.p.playing:
				if sounding >= bed_voices():
					l.w = 0.0            # all the beds there may be are sounding: it comes in once one has faded out
					continue
				sounding += 1
				l.w = minf(l.w, 0.004)   # from next to nothing, however long the frame was: a bed never begins with a step
				l.p.volume_db = linear_to_db(l.w) + amb + l.db
				l.p.play(_bed_rng.randf() * l.p.stream.get_length())   # beds never start from the same place twice
				_start_peak = maxf(_start_peak, db_to_linear(l.p.volume_db))
			_loud(l.p, linear_to_db(l.w) + amb + l.db)
		elif l.p.playing:
			l.p.stop()
			sounding -= 1

func _process(dt: float) -> void:
	if not started:
		return
	dt = minf(dt, 0.1)     # a long frame (a track being decoded) must not jump a fade
	_sit = move_toward(_sit, 1.0 if sitting() else 0.0, dt * 0.4)   # (a few seconds: sitting back is not a switch)
	_scan_t -= dt
	if _scan_t <= 0.0:
		_scan_t = 0.25
		_scan()
	_layer_step(dt)
	_music_step(dt)
	if not Prefs.sound:
		return
	for b in _voices:
		var v: Dictionary = _voices[b]
		v["t"] = float(v["t"]) - dt
		if float(v["t"]) > 0.0:
			continue
		var entry: Dictionary = v["entry"]
		var every: Array = entry.get("every", [4.0, 9.0])
		v["t"] = _rng.randf_range(float(every[0]), float(every[1]))
		var shots: Array = entry.get("shots", [])
		if not shots.is_empty():
			_emit(shots[_rng.randi() % shots.size()], _hear(v["pos"]).y, float(v["g"]))
	if not auto_life:
		return
	for i in LIFE.size():
		_life_t[i] -= dt
		if _life_t[i] > 0.0:
			continue
		var e: Array = LIFE[i]
		_life_t[i] = _rng.randf_range(float(e[2]), float(e[3]))
		var c := float(_cond.get(e[1], 0.0))
		if c >= 0.25:
			var pan := _rng.randf_range(-0.8, 0.8)
			var g := float(e[4]) * minf(1.0, c) * lerpf(0.65, 1.0, _close)
			_emit(e[0], pan, g)
			if e.size() > 5:     # a few more of the same, at a worker's pace
				var run: Array = e[5]
				_runs.append([e[0], pan, g, float(run[2]), _rng.randi_range(int(run[0]), int(run[1])) - 1, float(run[2])])
	for k in range(_runs.size() - 1, -1, -1):
		var r: Array = _runs[k]
		r[3] = float(r[3]) - dt
		if float(r[3]) > 0.0:
			continue
		_emit(r[0], r[1], float(r[2]) * _rng.randf_range(0.75, 1.0))
		r[4] = int(r[4]) - 1
		r[3] = float(r[5]) * _rng.randf_range(0.92, 1.12)
		if int(r[4]) <= 0:
			_runs.remove_at(k)
