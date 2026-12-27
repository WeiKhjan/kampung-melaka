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
##   Hour:   dawn chorus (sky.t 0.93..0.2), thinner birds through the day, crickets / geckos / frogs by
##           night, owls at night, rain and far thunder.
##   Place:  what the camera looks at, from Terrain's static helpers (shore, water_dist, forest, hill, site):
##           surf near the sea, running water by the river, the waterfall (sites 0 and 1), cicadas and far
##           calls at the forest edge, wind on high ground. Each site has its own balance and wildlife
##           (0 Kuala Melaka: gentle surf, gulls; 1 Kinabalu: wind, owls, high thin birds; 2 Langkawi: strong
##           surf, sea eagles; 3 Taman Negara: loudest jungle, a far tiger at night; 4 Rajang: big water,
##           hornbills).
##   Buildings: the nearest BLD_VOICES buildings to the focus each get a voice from BUILDING_SOUNDS -
##           clear when zoomed in, gone at whole-island zoom. A building sounds busy only while it works
##           (Bld.idle_reason == "" when that field exists, else workers > 0); a shop that is short of
##           goods or hands gets its "idle" voice (a fly and a swat); asleep buildings use "night" if given.
##     set_scene({"sea": 0.6, "crowd": 0.3}, fade := 1.5)   extra layers by hand, on top of the automatic ones
##                                                          (keys: a loop name with or without "amb_")
##     auto_scene(focus, terrain := null)                   the place layers for a spot (called automatically
##                                                          while auto_place is true)
##     auto_place, auto_buildings, auto_life := true        switch the automatic parts off one by one
##     voices(), layers()                                   what is sounding now (for tests and debugging)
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
##       gecko, frog, owl, gull, sea_eagle, bird_song, bird_lone, fly_buzz
##   people (wordless): baby_cry, children_laugh, laugh, cough, cheer, clap, kiai, work_call, vendor_call
##   town and ceremony: drum_call, gong_big, gong_small, gong_phrase, bell_temple, beduk, handbell, shop_bell,
##       conch, ship_horn_conch, wood_fish, clapper, silat_drum, hand_drum, lion_drum_hit, cymbal_crash,
##       kompang_roll, sape_phrase, top_spin, swat, coin_tin, coin_count, abacus, scales, mortar, drawer, cloth,
##       stamp, bowstring, fletch
##   fire and weather: firework_launch, firework_burst_small, firework_burst_big, firework_crackle,
##       firecracker_string, bamboo_cannon, fountain_fizz, ember_hiss, thunder, wave_wash
## LOOPS (set_scene keys, also used by the automatic soundscape): amb_dawn, amb_day, amb_night, amb_rain,
##   amb_sea, amb_river, amb_fall, amb_jungle, amb_wind, amb_fire, amb_lap, amb_trickle, amb_bubble, amb_bees,
##   amb_drone, amb_murmur, amb_crowd, amb_feast, amb_recite (the school's wordless sing-song).

const DIR := "res://assets/audio/"
const UI_VOICES := 4
const WORLD_VOICES := 12
const BLD_VOICES := 4          # buildings heard at once
const PAN_WIDTH := 0.7         # 1 = hard left / right at the screen edges
const MUSIC_DB := -7.0
const AMB_DB := -6.0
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
	"bell_temple": [1, 1, 1, -6.0, 3000, 0.00],
	"bellows": [2, 1, 1, -9.0, 700, 0.04],
	"bird_lone": [3, 1, 1, -12.0, 2500, 0.03],
	"bird_song": [5, 1, 1, -12.0, 1500, 0.03],
	"body_fall": [2, 0, 1, -9.0, 300, 0.06],
	"bowstring": [2, 1, 1, -9.0, 400, 0.05],
	"broom": [3, 1, 1, -10.0, 350, 0.05],
	"buffalo": [2, 1, 1, -8.0, 1500, 0.03],
	"build": [1, 1, 0, -6.0, 120, 0.00],
	"camera": [1, 0, 0, -8.0, 300, 0.00],
	"cart": [2, 1, 1, -9.0, 1500, 0.04],
	"cart_rail": [1, 1, 1, -9.0, 2500, 0.04],
	"cat": [2, 1, 1, -11.0, 1000, 0.03],
	"cheer": [2, 1, 1, -7.0, 2500, 0.04],
	"children_laugh": [2, 1, 1, -10.0, 2000, 0.03],
	"chop": [4, 0, 1, -7.0, 110, 0.05],
	"clang": [3, 0, 1, -8.0, 120, 0.05],
	"clap": [2, 1, 1, -9.0, 2000, 0.04],
	"clapper": [2, 1, 1, -9.0, 1500, 0.03],
	"cloth": [2, 1, 1, -13.0, 1200, 0.04],
	"coin": [2, 1, 0, -8.0, 70, 0.02],
	"coin_count": [2, 1, 1, -12.0, 700, 0.04],
	"coin_tin": [3, 0, 1, -9.0, 150, 0.04],
	"conch": [1, 1, 1, -8.0, 3000, 0.00],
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
	"gull": [3, 1, 1, -11.0, 1500, 0.03],
	"hammer_anvil": [4, 1, 1, -7.0, 110, 0.03],
	"hand_drum": [3, 1, 1, -8.0, 250, 0.03],
	"handbell": [2, 1, 1, -10.0, 500, 0.00],
	"hens": [3, 1, 1, -11.0, 500, 0.03],
	"hit": [4, 0, 1, -8.0, 70, 0.06],
	"hit_heavy": [3, 0, 1, -6.0, 120, 0.05],
	"hoe": [3, 0, 1, -8.0, 120, 0.06],
	"hornbill": [2, 1, 1, -9.0, 2000, 0.03],
	"kiai": [3, 1, 1, -9.0, 500, 0.03],
	"kompang_roll": [1, 1, 1, -5.0, 2500, 0.00],
	"laugh": [3, 1, 1, -11.0, 1500, 0.03],
	"lion_drum_hit": [3, 1, 1, -4.0, 120, 0.02],
	"loom": [3, 1, 1, -9.0, 300, 0.04],
	"monkey": [2, 1, 1, -10.0, 1500, 0.03],
	"mortar": [2, 1, 1, -11.0, 1200, 0.04],
	"net_splash": [2, 1, 1, -7.0, 600, 0.04],
	"ore_drop": [3, 1, 1, -8.0, 160, 0.05],
	"owl": [3, 1, 1, -10.0, 3000, 0.03],
	"page": [2, 0, 0, -12.0, 90, 0.05],
	"pan_wash": [2, 1, 1, -9.0, 900, 0.04],
	"pick": [4, 1, 1, -7.0, 120, 0.05],
	"plant": [3, 0, 1, -9.0, 120, 0.06],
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
	"wave_wash": [2, 1, 1, -9.0, 2500, 0.04],
	"win": [1, 1, 0, -5.0, 1500, 0.00],
	"wood_fish": [2, 1, 1, -10.0, 1500, 0.03],
	"work_call": [2, 1, 1, -9.0, 2500, 0.03],
}
# loop: gain dB
const LOOPS := {
	"amb_bees": -15.0, "amb_bubble": -15.0, "amb_crowd": -9.0, "amb_dawn": -10.0, "amb_day": -12.0,
	"amb_drone": -13.0, "amb_fall": -8.0, "amb_feast": -9.0, "amb_fire": -13.0, "amb_jungle": -12.0,
	"amb_lap": -13.0, "amb_murmur": -13.0, "amb_night": -13.0, "amb_rain": -8.0, "amb_recite": -12.0,
	"amb_river": -12.0, "amb_sea": -9.0, "amb_trickle": -15.0, "amb_wind": -13.0,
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
const LAP := {"loop": "amb_lap", "shots": ["creak", "wave_wash"], "every": [9.0, 20.0], "gain": 0.7}
const TRICKLE := {"loop": "amb_trickle", "shots": ["frog"], "every": [7.0, 16.0], "gain": 0.7}

## id -> {"loop": name or [names], "shots": [names; repeat one to make it commoner], "every": [min_s, max_s],
##        "when": "work" | "day" | "evening" | "night" | "always", "gain": 1.0,
##        "idle": {...} used while short of goods / hands, "night": {...} used at night when not working,
##        "dusk": {...} used around sunset}
const BUILDING_SOUNDS := {
	"istana": {"loop": "amb_murmur", "shots": ["gong_small", "gong_small", "gong_big", "footsteps"], "every": [12.0, 28.0], "when": "day", "gain": 0.8},
	"rumah": {"loop": "amb_murmur", "shots": ["stir_pot", "stir_pot", "pound", "cup", "broom", "hens", "baby_cry"], "every": [5.0, 12.0], "when": "day", "gain": 0.55, "night": CREAK},
	"rumah_panjang": {"loop": "amb_murmur", "shots": ["loom", "loom", "pound", "children_laugh", "rooster", "hens", "cup"], "every": [3.5, 8.0], "when": "day", "gain": 0.8, "night": CREAK},
	"sawah": {"loop": "amb_trickle", "shots": ["hoe", "plant", "plant", "thresh", "buffalo", "frog"], "every": [2.5, 6.0], "when": "work", "idle": TRICKLE, "night": TRICKLE},
	"jeti": {"loop": "amb_lap", "shots": ["net_splash", "fish_flop", "creak", "gull", "wave_wash"], "every": [3.0, 7.0], "when": "work", "idle": LAP, "night": LAP},
	"kandang": {"shots": ["hens", "hens", "duck", "buffalo", "rooster"], "every": [3.0, 8.0], "when": "day", "night": {"shots": ["hens"], "every": [18.0, 40.0], "gain": 0.4}},
	"pemburu": {"shots": ["bowstring", "fletch", "fletch", "deer_call"], "every": [4.5, 10.0], "when": "work"},
	"wayang": {"shots": ["gong_small", "hand_drum", "hand_drum", "gong_small", "clapper"], "every": [1.6, 4.0], "when": "work"},
	"ikan_bakar": {"shots": ["sizzle", "sizzle", "tap", "coin"], "every": [2.5, 6.0], "when": "work"},
	"tukar": {"shots": ["coin", "tap", "tap"], "every": [2.5, 6.0], "when": "work"},
	"akademi": {"shots": ["page", "abacus", "page", "drawer"], "every": [4.0, 9.0], "when": "work", "gain": 0.8},
	"semaian": {"shots": ["hoe", "plant", "plant", "rustle"], "every": [3.0, 7.0], "when": "work"},
	"balak": {"shots": ["chop", "chop", "chop", "saw", "saw", "tree_fall"], "every": [1.6, 4.0], "when": "work"},
	"kebun": {"loop": "amb_bees", "shots": ["rustle", "rustle", "bird_song"], "every": [3.5, 8.0], "when": "work", "gain": 0.8},
	"gudang": {"shots": ["sack_drop", "sack_drop", "cart", "abacus", "footsteps"], "every": [4.5, 10.0], "when": "day"},
	"perigi": {"shots": ["water_draw", "creak", "pour_water"], "every": [6.0, 13.0], "when": "day"},
	"kedai": {"loop": "amb_murmur", "shots": ["abacus", "abacus", "coin_count", "shop_bell", "cup"], "every": [3.5, 8.0], "when": "work", "gain": 0.8, "idle": IDLE},
	"pelabuhan": {"loop": "amb_lap", "shots": ["creak", "creak", "work_call", "work_call", "wave_wash", "sack_drop", "ship_horn_conch", "gull"], "every": [3.0, 7.0], "when": "work", "idle": LAP, "night": LAP},
	"gelanggang": {"shots": ["stamp", "stamp", "kiai", "kiai", "silat_drum"], "every": [2.0, 5.0], "when": "work"},
	"menara": {"loop": "amb_wind", "shots": ["creak"], "every": [15.0, 30.0], "when": "day", "gain": 0.7, "night": {"loop": "amb_wind", "shots": ["clapper"], "every": [9.0, 18.0], "gain": 0.8}},
	"taman": {"loop": "amb_trickle", "shots": ["bird_song", "bird_song", "bird_lone"], "every": [4.0, 9.0], "when": "day", "gain": 0.8, "night": {"loop": "amb_trickle", "gain": 0.6}},
	"masjid": {"loop": "amb_murmur", "shots": ["footsteps", "pour_water"], "every": [10.0, 22.0], "when": "day", "gain": 0.5, "dusk": {"loop": "amb_murmur", "shots": ["beduk"], "every": [14.0, 26.0], "gain": 0.9}},
	"tokong": {"loop": "amb_fire", "shots": ["wood_fish", "wood_fish", "bell_temple"], "every": [5.0, 11.0], "when": "day", "gain": 0.8},
	"kuil": {"loop": "amb_drone", "shots": ["handbell", "handbell", "conch"], "every": [6.0, 13.0], "when": "day", "gain": 0.8},
	"tukang": {"loop": "amb_fire", "shots": ["hammer_anvil", "hammer_anvil", "hammer_anvil", "bellows", "quench"], "every": [1.5, 4.0], "when": "work", "idle": IDLE},
	"sinseh": {"shots": ["mortar", "mortar", "drawer", "pour_water"], "every": [4.0, 9.0], "when": "work", "idle": IDLE},
	"chetti": {"shots": ["coin_count", "coin_count", "scales", "page", "abacus"], "every": [4.0, 9.0], "when": "work", "idle": IDLE},
	"lombong": {"shots": ["pick", "pick", "pick", "rock_fall", "pan_wash", "cart_rail", "ore_drop"], "every": [1.8, 4.5], "when": "work"},
	"kaamatan": {"shots": ["gong_phrase", "pound", "pound"], "every": [5.0, 10.0], "when": "day"},
	"lihing": {"loop": "amb_bubble", "shots": ["pour_water", "laugh", "cup"], "every": [5.0, 11.0], "when": "work", "gain": 0.8, "idle": IDLE},
	"gawai": {"shots": ["sape_phrase", "sape_phrase", "gong_small", "hand_drum"], "every": [6.0, 12.0], "when": "day"},
	"tabib": {"loop": ["amb_bubble", "amb_murmur"], "shots": ["mortar", "pour_water"], "every": [6.0, 12.0], "when": "work", "gain": 0.6, "idle": IDLE},
	"hospital": {"loop": "amb_trickle", "shots": ["cloth", "cough", "footsteps", "pour_water"], "every": [7.0, 15.0], "when": "always", "gain": 0.45},
	"sekolah": {"loop": "amb_recite", "shots": ["children_laugh", "hand_drum", "top_spin"], "every": [5.0, 11.0], "when": "work", "gain": 0.9},
	"kedai_tuak": {"loop": "amb_murmur", "shots": ["cup", "cup", "pour_water", "laugh", "laugh"], "every": [3.0, 7.0], "when": "work", "gain": 0.7, "idle": IDLE},   # tavern
	"warung": {"loop": "amb_feast", "shots": ["sizzle", "sizzle", "roti_slap", "pour_tea", "cup", "cup", "laugh"], "every": [2.0, 5.0], "when": "work", "gain": 0.8, "idle": IDLE},
	"pasar": {"loop": "amb_crowd", "shots": ["vendor_call", "vendor_call", "sizzle", "coin_count", "laugh"], "every": [2.5, 6.0], "when": "evening"},
	"kubur": {"loop": "amb_wind", "shots": ["bird_lone"], "every": [16.0, 36.0], "when": "day", "gain": 0.45, "night": {"loop": "amb_wind", "gain": 0.35}},
	"kubur_india": {"loop": "amb_wind", "shots": ["bird_lone"], "every": [16.0, 36.0], "when": "day", "gain": 0.45, "night": {"loop": "amb_wind", "gain": 0.35}},
	"kubur_kadazan": {"loop": "amb_wind", "shots": ["bird_lone"], "every": [16.0, 36.0], "when": "day", "gain": 0.45, "night": {"loop": "amb_wind", "gain": 0.35}},
	"kubur_iban": {"loop": "amb_wind", "shots": ["bird_lone"], "every": [16.0, 36.0], "when": "day", "gain": 0.45, "night": {"loop": "amb_wind", "gain": 0.35}},
	"balai": {"loop": "amb_crowd", "shots": ["drum_call", "gong_big", "clap", "cheer"], "every": [8.0, 18.0], "when": "day", "gain": 0.7},
}

## Wildlife and weather that come and go: [sound, condition, min_s, max_s, gain]. A condition is a 0..1
## strength worked out in _scan(); nothing plays below 0.25.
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
	["gull", "gulls", 8.0, 22.0, 0.45],
	["sea_eagle", "eagles", 12.0, 30.0, 0.5],
	["tiger_far", "tiger", 45.0, 120.0, 0.6],
	["wave_wash", "sea", 6.0, 15.0, 0.4],
]

## Per site: how strong the sea, river, jungle and wind are (see Terrain.SITES for the order).
const SITE_MIX := [
	{"sea": 0.8, "river": 1.0, "jungle": 1.0, "wind": 0.0},
	{"sea": 0.8, "river": 1.0, "jungle": 0.9, "wind": 0.55},
	{"sea": 1.3, "river": 0.5, "jungle": 0.9, "wind": 0.12},
	{"sea": 0.6, "river": 1.0, "jungle": 1.4, "wind": 0.0},
	{"sea": 0.6, "river": 1.4, "jungle": 1.1, "wind": 0.0},
]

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
var web_sample_budget := 560.0    # seconds of music and beds the web build may decode into memory (see WEB above, and web_budget)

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
		_life_t.append(randf_range(float(e[2]) * 0.3, float(e[3])))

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
	g *= lerpf(1.0, 0.22, pow(_zt, 0.8))       # the whole island at once is a faint blend
	var vs := get_viewport().get_visible_rect().size
	var half_w := maxf(1.0, 0.5 * _zoom * maxf(1.0, vs.x / maxf(1.0, vs.y)))
	return Vector2(g, clampf(d.dot(RIGHT) / half_w, -1.0, 1.0))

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
			_zt = clampf(inverse_lerp(CamRig.ZOOM_MIN, CamRig.ZOOM_MAX, _zoom), 0.0, 1.0)
			_has_rig = true
	if game == null or not is_instance_valid(game):
		game = null
		var par := get_parent()
		if par != null and par.get("game") is Object:
			game = par.get("game")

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
	var now := Time.get_ticks_msec()
	if now - int(_last.get(n, -100000)) < int(d[4]):
		return
	var is_ui := int(d[2]) == 0
	var lin := gain * db_to_linear(float(d[3])) * (vol_ui if is_ui else vol_world)
	if lin < 0.003:
		return
	var takes := int(d[0])
	var file := n
	if takes > 1:
		var k := randi() % takes
		if k == int(_last_take.get(n, -1)):
			k = (k + 1) % takes
		_last_take[n] = k
		file += str(k + 1)
	var s := _stream(file + (".ogg" if int(d[1]) == 1 else ".wav"))
	if s == null:
		return
	var spread := float(d[5])
	var pitch := randf_range(1.0 - spread, 1.0 + spread) if spread > 0.0 else 1.0
	lin *= randf_range(0.85, 1.0) if spread > 0.0 else 1.0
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
		var p := _ui[slot]
		p.stream = s
		p.pitch_scale = pitch
		p.volume_db = linear_to_db(lin)
		p.play()
		_ui_end[slot] = now + ms
		return
	var slot := -1
	var weakest := 0
	for i in WORLD_VOICES:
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
		var st := ResourceLoader.THREAD_LOAD_LOADED if _music.has(cur.path) else ResourceLoader.load_threaded_get_status(cur.path)
		if st == ResourceLoader.THREAD_LOAD_LOADED:
			var s: AudioStream = _music[cur.path] if _music.has(cur.path) else ResourceLoader.load_threaded_get(cur.path) as AudioStream
			if s is AudioStreamOggVorbis:
				(s as AudioStreamOggVorbis).loop = true
			_music[cur.path] = s   # see _music: the same track must come back as the same object
			cur.p = _loop_player(s, cur.path)
			cur.p.volume_db = -80.0
			cur.p.play()
			cur.state = 2
		elif st != ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			_tracks.erase(cur)
			cur = null
	var arrived := cur != null and cur.state == 2
	var gain := vol_music * _balai * (1.0 - 0.3 * _bld_focus)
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
		tr.p.volume_db = linear_to_db(maxf(1.0e-4, sin(tr.vol * PI * 0.5) * gain)) + MUSIC_DB + tr.db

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
const BEDS_LEN := 320.0           # and for all the beds together (they are 319 s)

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
## device that says it has memory to spare (all the music and beds are about 1230 s, 430 MB, and only a
## whole year of festivals brings them all), less on a phone or tablet, where a tab that grows too big is closed.
## mem: navigator.deviceMemory in GB (0 = the browser does not say).
static func web_budget(mem: float, desktop: bool) -> float:
	if mem >= 8.0 or (desktop and mem <= 0.0):
		return 1.0e9
	if mem >= 4.0 or desktop:
		return 860.0     # the day, every bed, and four festivals or so
	return 560.0         # the day and every bed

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

## Sea, river, waterfall, jungle and wind for a spot on the map, from Terrain's static helpers.
## (terrain is not needed - the helpers are static - but is accepted so callers can pass theirs.)
func auto_scene(focus: Vector3, _terrain: Object = null) -> void:
	var mix: Dictionary = SITE_MIX[clampi(Terrain.site_id, 0, SITE_MIX.size() - 1)]
	var r := clampf(_zoom * 0.3, 1.5, 8.0)
	var sea := 0.0
	var river := 0.0
	var jungle := 0.0
	var high := 0.0
	var pts := [Vector2.ZERO, Vector2.ZERO, Vector2(r, 0), Vector2(-r, 0), Vector2(0, r), Vector2(0, -r)]
	for o: Vector2 in pts:   # the focus counts twice
		var x := focus.x + o.x
		var z := focus.z + o.y
		var sh := Terrain.shore(x, z)
		sea += smoothstep(8.0, 0.5, sh)
		river += smoothstep(4.5, 0.3, Terrain.water_dist(x, z)) * smoothstep(1.5, 5.5, sh)
		jungle += smoothstep(-3.5, 1.5, Terrain.forest(x, z))
		high += smoothstep(0.4, 3.0, Terrain.hill(x, z))
	var k := 1.0 / pts.size()
	sea = minf(1.0, sea * k * float(mix["sea"]))
	river = minf(1.0, river * k * float(mix["river"]))
	jungle = minf(1.0, jungle * k * float(mix["jungle"]))
	var fall := 0.0
	var pools: Array = Terrain.site().get("pools", [])
	if Terrain.site_id <= 1 and not pools.is_empty():   # the falls drop into the first pool
		var p: Array = pools[0]
		fall = smoothstep(9.0, 1.5, Vector2(focus.x - float(p[0]), focus.z - float(p[1])).length())
	var wind := minf(1.0, float(mix["wind"]) + 0.3 * high * k)
	var clear := 1.0 - 0.4 * _zt       # from far off everything is a little fainter
	_place = {"sea": sea * clear, "river": river * clear, "fall": fall * clear, "jungle": jungle, "wind": wind * clear}

func _scan() -> void:
	_read_rig()
	var on := started and Prefs.sound
	var t := sky.t if sky != null else 0.25
	var night := sky.night if sky != null else 0.0
	var rain := sky.rain_strength if sky != null else 0.0
	var dry := 1.0 - 0.82 * rain
	var dawn := 0.0
	if t > 0.9 or t < 0.25:
		dawn = smoothstep(0.93, 1.0, t) if t > 0.5 else 1.0 - smoothstep(0.1, 0.22, t)
	var dayw := clampf(1.0 - night * 1.5, 0.0, 1.0)
	var nightw := smoothstep(0.35, 0.8, night)
	if auto_place and _has_rig:
		auto_scene(_focus)
	elif auto_place:
		_place = {}
	var sea := float(_place.get("sea", 0.0))
	var river := float(_place.get("river", 0.0))
	var jungle := float(_place.get("jungle", 0.0))
	var fall := float(_place.get("fall", 0.0))
	var site := clampi(Terrain.site_id, 0, 4)
	_targets.clear()
	_targets["amb_dawn"] = dawn * dry
	_targets["amb_day"] = dayw * (1.0 - 0.6 * dawn) * 0.8 * dry
	_targets["amb_night"] = nightw * (1.0 - 0.6 * rain) * (1.0 + 0.3 * jungle)
	_targets["amb_rain"] = rain
	_targets["amb_sea"] = sea
	_targets["amb_river"] = river * (1.0 - 0.6 * fall)
	_targets["amb_fall"] = fall
	_targets["amb_jungle"] = jungle * (0.25 + 0.75 * dayw) * dry
	_targets["amb_wind"] = maxf(float(_place.get("wind", 0.0)), 0.76 * rain * rain)
	_cond = {
		"dawn_village": dawn * (1.0 - jungle) * dry,
		"day_open": dayw * (1.0 - 0.5 * sea) * dry * 0.8,
		"day_mountain": (dayw * dry) if site == 1 else 0.0,
		"night": nightw * dry,
		"night_mountain": (nightw * dry) if site == 1 else 0.0,
		"night_water": nightw * maxf(river, 0.4 * sea),
		"jungle_day": jungle * dayw * dry,
		"hornbill": jungle * dayw * dry * float([0.7, 0.7, 0.7, 1.0, 1.3][site]),
		"gulls": sea * dayw * dry * float([1.0, 0.3, 0.5, 0.3, 0.3][site]),
		"eagles": (sea * dayw * dry) if site == 2 else 0.0,
		"tiger": (nightw * (0.4 + 0.6 * jungle)) if site == 3 else 0.0,
		"sea": sea,
	}
	_scan_buildings()
	for n: String in _bld_targets:
		_targets[n] = maxf(float(_targets.get(n, 0.0)), float(_bld_targets[n]))
	for n: String in _scene:
		_targets[n] = maxf(float(_targets.get(n, 0.0)), float(_scene[n]))
	for n: String in _targets:
		if not on:
			_targets[n] = 0.0
		elif float(_targets[n]) > 0.004 and not _layers.has(n) and LOOPS.has(n):
			var l := Layer.new()
			l.path = DIR + n + ".ogg"
			l.db = float(LOOPS[n])
			_layers[n] = l

func _bld_center(b: Object) -> Vector3:
	var i := float(b.get("i"))
	var j := float(b.get("j"))
	if b.has_method("w") and b.has_method("d"):
		return Vector3(i + float(b.call("w")) * 0.5, 0.0, j + float(b.call("d")) * 0.5)
	return Vector3(i + 1.0, 0.0, j + 1.0)

## Which of a building's voices fits what it is doing now ({} = silent).
func _bld_entry(b: Object) -> Dictionary:
	var e: Dictionary = BUILDING_SOUNDS[b.get("id")]
	var t := sky.t if sky != null else 0.25
	var night := sky != null and sky.night > 0.6
	var reason = b.get("idle_reason")
	var known := reason is String
	var working := true
	if known:
		working = reason == ""
		if reason in ["no_worker", "no_input", "stock_full", "store_full", "no_tree"]:
			return e.get("idle", {})
	else:
		var slots = b.get("slots")
		if slots is int and slots > 0:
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
			ok = working if known else (t > 0.42 and t < 0.8)
	if ok:
		return e
	if night and e.has("night"):
		return e["night"]
	return {}

func _scan_buildings() -> void:
	_bld_targets.clear()
	_bld_focus = 0.0
	_balai = 1.0
	var blds = game.get("blds") if game != null else null
	if not auto_buildings or not _has_rig or not (blds is Array) or not started or not Prefs.sound:
		_voices.clear()
		return
	var zg := 1.0 - smoothstep(0.3, 0.85, _zt)      # zoomed right out, buildings melt into the bed
	var reach := 2.5 + _zoom * 0.45
	var best: Array = []
	for b in blds:
		if not (b is Object) or not BUILDING_SOUNDS.has(b.get("id")):
			continue
		var c := _bld_center(b)
		var dist := Vector2(c.x - _focus.x, c.z - _focus.z).length()
		if b.get("id") == "balai" and _held.begins_with("fest_"):
			_balai = lerpf(0.88, 1.0, smoothstep(20.0, 4.0, dist))   # a feast is heard all over the kampung, a little fuller by the hall
		if dist > reach or zg <= 0.01:
			continue
		var entry := _bld_entry(b)
		if entry.is_empty():
			continue                 # silent just now: it takes no one's place
		var g := zg * smoothstep(reach, reach * 0.25, dist)
		best.append([g * (1.25 if _voices.has(b) else 1.0), g, b, c, entry])   # one already heard holds its place
	best.sort_custom(func(a: Array, c: Array) -> bool: return float(a[0]) > float(c[0]))
	var keep := {}
	for k in mini(best.size(), BLD_VOICES):
		var b: Object = best[k][2]
		var entry: Dictionary = best[k][4]
		keep[b] = true
		var g := float(best[k][1]) * float(entry.get("gain", 1.0))
		var v: Dictionary = _voices.get(b, {})
		if v.is_empty() or not is_same(v["entry"], entry):
			var every: Array = entry.get("every", [4.0, 9.0])
			v = {"entry": entry, "t": randf_range(0.15, 0.6) * float(every[0]), "id": b.get("id")}
			_voices[b] = v
		v["g"] = g
		v["pos"] = best[k][3]
		_bld_focus = maxf(_bld_focus, float(best[k][1]))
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

func _layer_step(dt: float) -> void:
	var amb := AMB_DB + linear_to_db(maxf(1.0e-4, vol_world))
	for n: String in _layers:
		var l: Layer = _layers[n]
		var target := float(_targets.get(n, 0.0))
		if l.state == 0 and target > 0.004:
			l.state = 1 if (ResourceLoader.exists(l.path) and ResourceLoader.load_threaded_request(l.path) == OK) else 3
			if l.state == 3:
				push_warning("Sfx: missing ambience file %s" % l.path)
		if l.state == 1:
			var st := ResourceLoader.load_threaded_get_status(l.path)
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
				l.p.play(randf() * l.p.stream.get_length())   # beds never start from the same place twice
			l.p.volume_db = linear_to_db(l.w) + amb + l.db
		elif l.p.playing:
			l.p.stop()

func _process(dt: float) -> void:
	if not started:
		return
	dt = minf(dt, 0.1)     # a long frame (a track being decoded) must not jump a fade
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
		v["t"] = randf_range(float(every[0]), float(every[1]))
		var shots: Array = entry.get("shots", [])
		if not shots.is_empty():
			_emit(shots[randi() % shots.size()], _hear(v["pos"]).y, float(v["g"]))
	if not auto_life:
		return
	for i in LIFE.size():
		_life_t[i] -= dt
		if _life_t[i] > 0.0:
			continue
		var e: Array = LIFE[i]
		_life_t[i] = randf_range(float(e[2]), float(e[3]))
		var c := float(_cond.get(e[1], 0.0))
		if c >= 0.25:
			_emit(e[0], randf_range(-0.8, 0.8), float(e[4]) * minf(1.0, c) * (1.0 - 0.35 * _zt))
