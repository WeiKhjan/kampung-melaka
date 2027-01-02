# Performance audit

The largest rendering savings came from grouping plants by mesh and checking which parts of the forest can contribute to a frame. Each view keeps the original models, material and wind shaders, shadow settings, distance thresholds, post-processing and render scale. A tree outside the view stays in the draw if its shadow can reach the visible ground.

The measurements below compare the original audit branch with its base at `ec6e89a`. Later changes on `main` already adopted the original WebP files and added a Windows export. The package savings below include that shared change and should only be counted once.

## Rendering work

Representative frames from the merged cinematic build (`ec6e89a`) and this revision. Godot 4.6.3, Compatibility renderer, Mesa llvmpipe, 896 × 504, seed 835. The counts include shadow passes. Moving villagers can change the totals slightly between runs.

| View | Draw calls before | Draw calls after | Primitives before | Primitives after |
|---|---:|---:|---:|---:|
| Village at dawn | 628 | 224 | 2,472,284 | 1,950,529 |
| Jungle close-up | 313 | 146 | 1,312,258 | 886,667 |
| Village overview | 1,089 | 271 | 3,596,403 | 3,405,421 |
| Whole forested island | 1,192 | 301 | 2,108,601 | 2,108,384 |
| Town square | 877 | 663 | 2,117,272 | 1,713,670 |
| Town close-up | 501 | 401 | 1,478,658 | 1,132,161 |
| Night market | 1,096 | 760 | 2,614,650 | 2,237,982 |
| River | 359 | 207 | 1,326,238 | 923,593 |
| Whole settled island | 1,612 | 968 | 2,307,439 | 2,302,087 |

At island scale almost every plant is visible. The savings there come from fewer draw calls. The close views also skip substantial geometry. In a separate check, the renderer drew the same frozen instant twice, first with culling enabled and then with all standing plants submitted. All nine pairs matched pixel for pixel on this renderer.

## The browser: people take turns, and nothing is made ready during play

In a browser everything runs on one thread, and the scripts take one and a half times to twice as long as in the app. Chromium with a software renderer, 896 × 504, full quality, the drawing itself left out (it says nothing about a real graphics chip): milliseconds of the main thread for one picture. Both builds were measured in turn, three runs of 20 seconds each, the middle one of the three. **Other programs were running on the machine: the same graphics calls took between 4 and 8 ms. Differences under a fifth mean nothing:** so Saver is not proven to be faster on average, and the small kampung is not faster, perhaps a millisecond slower. (In its six runs the visitors' figures were still made every 1.6 seconds, not every six.)

| | Before | After |
|---|---:|---:|
| Big town, average (three runs) | 60.0 (51–66) | 38.3 (35–48) |
| Big town, 95th percentile | 95 | 62 |
| Big town, of it the people | 24.0 | 12.7 |
| Big town on Saver, average | 42.5 (41–45) | 38.3 (36–40) |
| Big town on Saver, of it the people | 23.2 | 14.3 |
| Small kampung, average (six runs) | 15.7 (12–19) | 16.8 (13–20) |
| Small kampung, average over two minutes (one run) | 14.1 | 15.3 |
| Small kampung, stops over 100 ms in the first two minutes, dusk among them (one run) | 12, the longest 527 ms | 4, the longest 175 ms |
| Small kampung, programs linked after the start (the same run) | 37 | 0 |
| **From opening to playing (the same run)** | **24 s** | **35 s** |

- **Turns** (`turns.gd`): only when the pictures come too slowly and it is the people who take the time. Then those out of the picture, or only a few pixels tall, are thought through every second to fourth picture, with the time in between saved up. Never in checks, in the automatic player's game or in a Cabaran run. `--turns=N` forces it; the check `thrift` compares the same town with and without.
- **Paths, piles, floor maps and figures** do the same work with less: seeded games end the same to the letter.
- **Behind the loading screen** (`warm.gd`; for the apps see the next section) everything that would be drawn for the first time later is drawn once, by day and by lamplight. That is what makes the start longer. How much longer on a real graphics chip is not known.
- **The next visitors' figures** (`ahead.gd`) are made one at a time, one every six seconds. (Measured here when each was one picture of some 60 ms; since then a figure is made in six pieces, one to a picture.)
- **Tried and left out:** what people carry gathered into common draws. Of 70 to 80 things in view most were the only one of their kind, and the draw calls hardly fell.
- **Still there:** music and the sounds of a place are unpacked when first heard (80 to 150 ms); figures dressed for a festival (80 to 160 ms).

The aims were 28 ms for the big town and 11 ms for the small one. Neither was reached. No phone and no real graphics chip was measured.

## The apps: the first start prepares once

The graphics driver makes a program for every kind of thing when it is first drawn, and keeps it on the device. After installing, all of that fell into the first minutes of play. Now the first start of each build draws every kind once behind the loading screen (`warm.gd`), by day and by lamplight, for **45 seconds at the most**; what is not made by then is made in play, as before.

Played by a script: title, a building placed, a person tapped and followed, the album, dusk, night, rain, a house looked into, a festival's eve and day; 180 seconds, 448 × 252, llvmpipe, the phone's way of starting (`--stumble`). **These are not a phone's times.** The store of programs was empty and the driver's own cache switched off; two runs each, by turns, except that the "after" runs came last. Another program ran on the machine at times (load 2.4 to 5.6 on four cores).

| First start, everything cold | New kampung before | after | Big town before | after |
|---|---:|---:|---:|---:|
| Programs made during play | 147, 147 | 25, 15 | 154, 154 | 54, 37 |
| Stops over 50 ms | 55, 45 | 41, 42 | 168, 163 | 176, 179 |
| Stops over 250 ms | 20, 20 | 7, 6 | 26, 23 | 17, 12 |
| All stops over 50 ms together, seconds | 37, 36 | 8, 8 | 46, 42 | 19, 17 |
| The longest stop, seconds | 17.8, 15.9 | 2.3, 2.3 | 13.3, 11.4 | 1.8, 1.7 |
| **From opening to playing, seconds** | **62, 56** | **97, 95** | **60, 63** | **106, 105** |

- **The limit was reached in all of these runs**, with 55 to 63 of 93 kinds made. All 93 took 110 to 143 seconds here. Where the time is enough (the driver's cache filled by earlier runs: 5 seconds), 0 or 1 programs were made during play, against 148 and 161 before.
- **The order matters:** what takes longest and is wanted in the first minute comes first, seasonal things last. In alphabetical order the title still stood still for 4 seconds.
- **Why some stops stay with no program made:** the longest left are in the first drawing of a program already made. That may be this software renderer only; no phone was measured.
- **Small stops in the big town did not become fewer.** They are everyday work, not the first time.
- **Later starts** prepare nothing and took as long as before (28 to 42 seconds, before 30 to 42).
- **Memory:** 276 to 289 MB when play begins (275 to 288 before), at most 680 to 731 MB while starting, as before.
- **If it goes wrong:** a start that falls while preparing is followed by one without it, and this build does not try again. Going to another app in the middle: the next start does it again. After a fall of another kind, or a gentle start, nothing is prepared.

Spread over the play: figures are made in six pieces, one to a picture, visitors and the guests of tomorrow's feast ahead of time. Looking for a place on the land takes a third to a sixth of the time with the same answers (paths 290 to 45 ms, yards 250 to 55).

**Still there:** the search for a place when an evening begins (beds 10 ms each, several in one picture), people who change into festival dress together, music unpacked when first heard. When the picture quality is changed, by hand or by the speed check, every program is another one: see "Another picture quality in the middle of the game".

The check `first` plays all this and counts programs made in play; it lets the preparing run without the limit.

## The first look out of somebody's eyes, and how long the first start takes

Going over into somebody's own eyes for the first time stood still behind the grey veil, although the first start had prepared everything.
Measured in Cameron Highlands with `--demo=city` (118 people, 219 buildings), 640 x 360, a quarter of the resolution in the land, llvmpipe
with its own cache off and an empty store; load 4 to 5 on four cores. **These are not a graphics chip's times.** In milliseconds, from the tap
to the world whole again, and the programs made meanwhile:

| | Before: in all | longest picture | programs | After: in all | longest picture | programs |
|---|---:|---:|---:|---:|---:|---:|
| Everything prepared: by day, first time | 27,700 | 18,718 | 23 | 8,050 | 2,580 | 0 |
| the second time | 5,200 | 1,201 | 0 | 4,900 | 1,172 | 0 |
| in the rain, first time | 7,700 | 2,885 | 6 | 5,200 | | 0 |
| in the evening, first time | 5,400 | | 0 | 6,400 | | 1 |
| Preparing cut off at 45 s: by day, first time | 45,656 | 22,547 | 23 | 11,313 | 5,072 | 2 |
| in the rain, first time | 7,653 | 2,696 | 6 | 5,963 | 1,417 | 0 |
| A later start, nothing prepared in it: by day, first time | 32,908 | 15,692 | 0 | 14,905 | 6,565 | 0 |
| the second time | 10,646 | 2,727 | 0 | 5,090 | 1,208 | 0 |

- **The cause:** out of the eyes the haze is lit by the sun (`fog_sun_scatter`), in no other view. For the engine that is another program for
  every surface there is, and no start had drawn any with it. Now a trace of it, too little for any pixel, is always there (`EyeSky.LEAST`), so
  that both views use the same programs. The same pictures with and without it, 1280 x 720, zoom 3, 8 and 16: not one byte differs; -2.8 %,
  +4.8 % and +2.1 % work, which is within what this measure can tell.
- **The shader for solid things** came so late in the order that the limit of 45 seconds cut it off. It is now the first.
- **The plants** were sorted into forms one picture before those forms were made: thousands of errors, and some of them missing in that picture.
- **The scripts' own work** was not the cause: 80 to 100 ms for a picture at the switch, the second time as the first.
- **What is left in a later start:** some fifty programs are read from the store behind the veil, none is made. Having them all drawn beforehand
  did not shorten it here (6.8 s for the longest picture, 6.6 without), nor did making the plants' forms beforehand, and the scripts take 14 ms
  of that picture. So it is this renderer's first drawing of them, and nothing was built against it. The two lower rows were measured while
  other programs took more of the machine (load 4 to 8).
- **Other views, everything prepared:** the map of the places, sitting back, a house looked into, the album, congkak and wau, a boat and the
  Sultan's day and walk made no new program. The album's first picture still took 8.5 s here and the second 2.4, with none made: that is this
  renderer's own first drawing.
- **When the limit cuts the preparing off** before all is made that stands on the land, the land is drawn in its seven pieces (`FirstLight`) and
  not in one picture that stands still: 20 s before, 12 s for the longest piece after (load 5 to 7 in both runs).

**How long it still takes** (`how_long.gd`) is worked out from what has been prepared and how long that took, weighed by what each kind costs, from the
limit, and from the first picture of the land that comes after. In six first starts here: 120 s said, some 126 true; 40 and 42; 45 and 46, 50, 50 and 54. It is first said after 2.5 seconds at the least and a fourteenth of the work;
it never goes up, and below 4 seconds it says "almost ready". The check `loading` plays it at five speeds and with three kinds of luck.

The check `first` looks out of the eyes by day, in rain, in the evening and at night and lets no program be made; with the code before it
counts 31, 5 and 23. The check `eyes` counts the plants in the first picture.

## Light on water, glaze and wet stone

What the mirror in the water (`still_water.gd`), the clear coat, the film of water after rain and the lamps in damp air cost, and what pays for them. The big demo town, seed 835, 896 × 504, llvmpipe; work of the processor for one picture, the best of three. Other programs were running: differences under a tenth mean nothing.

| View | Draw calls before | after | Primitives before | after | Work before, ms | after, ms |
|---|---:|---:|---:|---:|---:|---:|
| Town square | 801 | 693 | 1,933,211 | 1,936,331 | 2,293 | 2,323 |
| Town close-up | 389 | 356 | 1,105,675 | 1,117,795 | 1,350 | 1,167 |
| Lamps at night | 924 | 813 | 2,395,097 | 2,396,057 | 3,387 | 2,700 |
| River | 368 | 351 | 1,158,348 | 1,172,508 | 1,847 | 1,657 |
| Harbour, close | 185 | 185 | 491,355 | 507,555 | 907 | 920 |
| Town after rain | 452 | 401 | 1,115,447 | 1,125,527 | 1,393 | 1,607 |
| Rain at night | 626 | 580 | 1,391,020 | 1,409,987 | 1,927 | 1,803 |
| Whole island | 1,279 | 1,143 | 2,500,799 | 2,500,799 | 3,217 | 3,030 |

- **The shadows of all people are one draw** (`crowd_shade.gd`). Each figure casts its shadow with an unseen ball; they were a hundred draws of the same ball.
- **The mirror** draws nothing twice: a spot of still water looks up its own column of the picture. A spot of water reads the depth at most 15 times and the picture 4 times. With the same water without it, in one run at 1280 × 720: +4 % work at the harbour, +5 % at the bridge. A second, mirrored picture of a quarter the size was measured beside it: +10 % and +16 %, and 184 and 280 draw calls more (218 to 402, 285 to 565). It needs a copy of the picture and its depth, which phones have to write out in the middle of a frame, so the water wears that shader only with water at 8 or more of 81 places of the screen, nearer than zoom 30, never on Saver; it goes when the picture has to be drawn coarser to keep up, and after the second time it stays away.
- **The water's own look** (`water_look.gdshaderinc`): 12 texture reads are written in `water.gdshader`, as many as before (the water beyond the edge is the same mesh now: see "Grass, water and wet ground"); a spot of the sea by day makes one fewer, in Saver fewer still. No draw call more. `--check=waves` counts them.
- **The clear coat** is one more branch, with no texture read. `test_surfaces.gd --against` with the older shader in the town: +1.4 %, +1.6 % and -2.1 % at zoom 3, 8 and 16.
- **After rain** the ground works out one reflection more; no texture read.
- **Lamps in damp air** use the cards that were there, up to 1.8 times as wide in heavy rain. In dry air they are a tenth wider.

No phone was measured.

## Feet that hold, and the soft shade under people and things

The same town (`test_rendering.gd --bench=1 --demo=city`, seed 835) without and with them. One draw holds the shade of all the people and animals. The shades of posts, pots, baskets, walls and stones lie in the one patch every building on land had already; only what stands over the water has a patch it had not before.

| View | Draw calls before | After | Primitives before | After |
|---|---:|---:|---:|---:|
| Town square | 691 | 696 | 2,323,344 | 2,325,100 |
| Town close-up | 403 | 405 | 1,590,877 | 1,591,247 |
| Night market | 789 | 798 | 2,524,393 | 2,527,375 |
| River | 326 | 330 | 2,420,490 | 2,420,920 |
| Whole settled island | 1,007 | 1,014 | 2,533,018 | 2,537,534 |

Script time on the build machine (`--check=feet` prints it): holding the feet takes 6 of the 70 microseconds of posing one person in full; who is small in the picture is posed without it. The shades of 25 people take 37 microseconds in a frame, and looking who is in the picture up to another 106 in a few frames four times a second. From zoom 11 outward there is none of it. Saver draws one soft patch under each person, as before. What the larger patches cost the graphics chip of a phone has not been measured.

## Grass, water and wet ground

- **The sea beyond the edge** is part of the map's own water mesh (`Terrain.widen_water`): one draw and one shader for all of it, where there was a second sea in the shader of the land beyond. `outland.gdshader` has 5 texture reads written in it now, it had 13; `water.gdshader` has 12, as before. `--check=waves` counts them. The strip along the coast is finer out there: 2,000 triangles more in the whole picture.
- **The grass that leans** is told of at most 10 places (`Wake`), and reads no texture for it. A blade outside the box round all of them does no more than that one comparison. No draw call more.
- **Rings round who wades**: at most 16, worked out in `water.gdshader` inside the box round them, without a texture read and without a draw call.
- **Wet prints** are one draw, and **the drops from the eaves** another, each only while there are any: 72 drops at most, from the five houses nearest the middle of the picture. The roofs are read from the models a little in every frame and once for each model.
- **The slow drying** is a few sums in the shaders of the ground and of everything built (`damp.gdshaderinc`), from maps they read already.
- From zoom 13 outward, and on Saver, there is no leaning, no ring, no print and no drop.

Pictures before and after (1280 x 720, a large town by the sea), draw calls: shore by day 253 and 253, at dusk 270 and 270, in rain 267 and 267, at night 262 and 262, the other shore 201 and 201, far out 654 and 654, turned 238 and 240; among the houses after rain, with prints and drops, 431 and 433.

The shader of everything built, `test_surfaces.gd --against` with the one before, in dry weather: -0.6 %, -1.2 % and +0.6 % at zoom 3, 8 and 16, which is as much as two runs of the same differ. No phone was measured.

Script time of `Wake` on a busy build machine with 69 people and animals in the picture: 0.26 ms in the middle one of 600 frames (`--check=wet` prints it). The ground under somebody is only looked at again when they have gone on a little; asked every frame it was 1.6 ms.

## The golden hour and the sky in the water

The big demo town, seed 835, 640 x 360, llvmpipe on one thread; work of the processor for one picture. *Shaders*: the older text of all shaders this touches (water, ground, buildings, leaves, crowns, turf, the finish) and the new one in one running game, by turns, the middle of 8 pairs (street at noon 12). *Whole game*: both versions side by side, the middle of 4 rounds and, in brackets, the lowest and the highest; that counts the lower sun and its shadows too.

| View | Draw calls before | After | Shaders | Whole game |
|---|---:|---:|---:|---:|
| Sea, noon | 260 | 258 | +1.6 % | +1.3 % (-3.7 to +3.7) |
| Sea, evening | 207 | 207 | +1.8 % | +0.4 % (-0.6 to +1.8) |
| River, noon | 401 | 401 | +0.0 % | -2.5 % (-5.9 to +0.5) |
| River, evening | 422 | 422 | -0.6 % | -2.4 % (-3.0 to +3.6) |
| Street, noon | 425 | 425 | +0.8 % | +4.3 % (-0.5 to +8.8) |
| Street, evening | 483 | 487 | +0.0 % | -0.7 % (-3.4 to +9.5) |
| Whole island, noon | 1,275 | 1,277 | -0.4 % | +1.9 % (-0.3 to +4.1) |
| Whole island, evening | 1,332 | 1,334 | +0.4 % | +0.7 % (-1.8 to +4.1) |

The same shaders against themselves differ by up to 0.8 % in the first way of measuring. In the second the people do not stand in the same places, and two rounds differ by more than the two versions: the street at noon is not proven to be under 3 % by it.

- **The clouds in the water** are two texture reads; the two that the low sun had before are gone, so `water.gdshader` has 12 as before (`--check=waves` counts them). By day a spot of open water makes two more than it did. Puddles make one, only where they stand. The clear coat and the flooded paddy make none.
- **The path of the low sun** uses the reads of the glints that were there, and is not worked out while there is none.
- No pass, no camera, no picture file, no varying and no draw call more. Three global uniforms more: `sky_clouds`, `cloud_light`, `sun_path`.
- **Saver** has the light of the golden hour and no clouds in the water: none of their reads is made, and its water reads one texture less at the low sun than before.

No phone was measured.

## Out of the walker's own eyes

`--demo=city --eyes=cost` with `--shot=`, 1280 x 720, seed 835, at noon. What is drawn for one picture (with its shadows), and the work of
the game's own scripts on a build machine that was busy with other things, the middle one of 90 pictures with nothing drawn: good for a
comparison only.

| Place | Usual walk: draw calls | Out of the eyes | Usual walk: triangles | Out of the eyes | Scripts, usual | Scripts, eyes |
|---|---:|---:|---:|---:|---:|---:|
| The square | 362 | 627 | 0.92 M | 1.33 M | 29.8 ms | 22.4 ms |
| The market | 345 | 838 | 0.96 M | 1.67 M | 17.5 ms | 22.2 ms |
| The town from the beach | 227 | 1,260 | 0.52 M | 2.19 M | 15.7 ms | 22.1 ms |
| Along the beach | 235 | 366 | 0.52 M | 0.51 M | 16.3 ms | 16.3 ms |
| In the wood | 309 | 296 | 1.03 M | 0.60 M | 14.6 ms | 16.7 ms |
| For comparison: the whole town from above | 1,459 | | 2.74 M | | 17.6 ms | |

So it is dearer than the usual walk, up to five times the draw calls where one looks across the whole town, and in every place below the
whole town from above. Before the plants were sorted by distance the square was 5.4 M triangles and the town from the beach 6.1 M.

- **Plants** have their many small leaves within 5 tiles (not on Saver), their usual form to 13, the plainest beyond, and grass and flowers
  are gone from 23. What stands outside the picture is not drawn unless its shadow falls into it. That is looked at anew after half a tile
  or ten degrees of turning: 1.0 to 1.4 ms. The two more forms are made when somebody first looks out of their eyes.
- **Nothing is drawn beyond 50 tiles**, 30 on Saver; the haze has taken it before. Shadows reach 15 tiles, 12 on a phone, 10 on Saver: one
  picture of the shadows serves for all, and farther out the near ones would have steps along their edges.
- **Solid things are drawn from both sides** by a shader of their own; it is made behind the loading screen, in an app the first of all.
- **The first time** used to stand still for long: see "The first look out of somebody's eyes".
- **In the usual view** there is one comparison more in some shaders and scripts, no draw call and no texture read. Draw calls of the town
  before and after, at zoom 8 and 60: 665 and 671, 1,249 and 1,246 (the people do not stand in the same places). The shader of everything
  built, `test_surfaces.gd --against` with the one before: -3.0 %, +0.6 % and +1.2 % at zoom 3, 8 and 16; against itself it differs by
  -3.4 % and -1.7 % at zoom 3 and 8.

No phone was measured.

## Crowds that live, and fights in two parts

Nothing is drawn that was not there before: no mesh, no draw call. Script time on the build machine (`--check=crowds` prints it): a way of standing costs as much as the animation it stands in for, within what the measure can tell (63 microseconds against 63 for one person posed in full in a quiet run, 117 against 108 in a busy one). Whom people look at is settled five times a second, for those in the picture alone and only when a person is at least 36 pixels tall: 176 microseconds for a crowd of 20, so 9 for each of them, in one frame of twelve (at 60 a second). Farther out, and for who is out of sight, there is none of it. The parts of a fight are a few sums a frame for those who fight.

## What is held, what weighs, what swings late

No draw call and no mesh instance more; a load on the head has two more strips of cloth, and a pole is bent in its mesh. Script time on the build machine (`--check=hands --only=hold` prints it), one person near the camera posed in full, before and after: with nothing in hand 48 and 50 microseconds, with a long tool 51 and 60, with a load in the arms 46 and 57, with a pole and two baskets 48 and 64. So 25 people near the camera, a third of them with loads, cost about 0.15 ms a frame more. It is one pendulum for each bearer and one spring for each person (there was one already), and the distance of a long handle from the head. Farther out, where people are posed without their faces, there is none of it, and in Saver nothing swings. The speed of walking is not touched: a loaded person takes more and shorter steps over the same ground.

## The crowns of the woods

Trees in the woods carry bunches of leaves cut out of one sheet (`leaves.png`, 512 × 256) instead of a few hundred single leaves over a ball. The same pictures with the older trees and with these, 1280 × 720, thousands of faces drawn (shadows included) and milliseconds of processor work per picture of the software renderer. Other programs ran beside it: differences below about a tenth mean nothing.

| Picture | Faces before | Faces after | ms before | ms after |
|---|---:|---:|---:|---:|
| Taman Negara, close (zoom 4) | 1948 | 1098 | 3195 | 3458 |
| Taman Negara, usual (11) | 1157 | 890 | 3050 | 3038 |
| Taman Negara, far (30) | 1705 | 1456 | 4265 | 4142 |
| Taman Negara, whole map (76) | 2009 | 1715 | 4602 | 3853 |
| ...Saver, far | 1546 | 1320 | 3838 | 4118 |
| ...Saver, whole map | 1827 | 1562 | 3855 | 3385 |
| ...Saver, dusk (8) | 939 | 725 | 2505 | 2795 |
| Grown town, far | 2618 | 2295 | 4255 | 3940 |
| Grown town, whole map | 2885 | 2510 | 4500 | 3843 |
| ...Saver, far | 2431 | 2152 | 3912 | 3748 |
| ...Saver, whole map | 2669 | 2349 | 3795 | 3278 |

The draw calls are two more in each of these pictures. The leaves cover more of the screen than before, counted over one another (at most half as much again, which `--check=nature` holds them to), with a shader that works out far less for a spot. Near by, and on Saver in the middle distance, that comes out a little dearer; from afar, where a frame is dearest, a little cheaper. A phone's graphics chip weighs the two differently, and none was measured.

## The view turned round, and the hills before it

In the usual view nothing is drawn or reckoned for it: at the usual angle pictures of Kinabalu and Cameron, by day and by night, from a villager to the whole island, have the same draw calls and faces as before and are the same pixel for pixel. Turned, the view looks down more steeply where hills stand before the place, so there is less land in the picture; the far side of Kinabalu is drawn then (`Terrain.backs`), and the camera begins to see farther out when a hill stands there. The same turned pictures before and after, 480 × 270, draw calls / thousands of faces (shadows included) / milliseconds of this renderer:

| Picture | Turned by | Before | After |
|---|---:|---:|---:|
| Cameron, close (zoom 4) | 135 degrees | 177 / 1530 / 1350 | 188 / 1425 / 1260 |
| Cameron, usual (11) | 135 | 208 / 1141 / 1295 | 208 / 1141 / 1288 |
| Cameron, edge in the north (20) | 135 | 276 / 1315 / 1332 | 241 / 1128 / 1165 |
| Cameron, edge in the north (20) | -90 | 302 / 1468 / 1252 | 302 / 1456 / 1262 |
| Kinabalu, close (4) | 135 | 217 / 944 / 1180 | 198 / 647 / 652 |
| Kinabalu, usual (11) | -90 | 259 / 1028 / 1522 | 262 / 1038 / 1275 |
| Kinabalu, edge in the north (20) | -90 | 323 / 1219 / 1328 | 327 / 1230 / 1245 |

Script time on a busy build machine: 1.4 milliseconds in a picture in which the view turns or moves while it is turned, 0.05 when it is turned and still, 0.01 in the usual view (which is what it was). How high the land and its trees rise (`Skyline`) is worked out once after the land has been made, 55 milliseconds spread over some hundred pictures. `--check=around` looks at places all over the twelve lands from seven sides and holds the turned view to all this.

## Worn edges, paths in the grass, roofs that grow old

All of it lies in meshes, maps and shaders that were drawn before. The dark patch under a plot of earth or grass is gone, so there are fewer draw calls. The same six plots and the land round them, 480 × 300, nobody about, before and after (shadows included):

| Picture | Draw calls | Faces |
|---|---:|---:|
| Burial ground, close (zoom 5) | 243 → 237 | 1,010,297 → 1,010,445 |
| Shadow-play stage, usual (11) | 313 → 307 | 1,231,311 → 1,231,587 |
| Sports ground, usual (11) | 273 → 267 | 1,010,711 → 1,010,923 |
| Market, far (22) | 372 → 366 | 1,512,356 → 1,512,648 |

All models of the game together have 1.1 % more triangles (3,707,682 → 3,748,074): the wandering edges and the straw ends of the eaves.

Texture reads: none more for a pixel. One more for a corner of leaf, boards and shingles of a building (how old it is). A screen full of one kind, milliseconds of work of the software renderer (steps of 1.7): leaf 71.7 → 75.0, boards 71.7 → 71.7, shingles 71.7 → 73.3, earth 68.3 → 70.0; on Saver leaf 58.3 → 58.3, boards 66.7 → 68.3, shingles 63.3 → 63.3, earth 65.0 → 63.3. Saver leaves out the mended patches, the moss and the earth that creeps over paving. No phone was measured.

The paths (`Trails`) keep only the cells somebody has walked on, some 5,000 quarter tiles in a town of fifty after three days. They fade once in eight seconds (0.65 ms on a busy build machine) and are laid into the land map in another frame, where the repainting took 8.5 ms and takes 10.2 ms with 5,000 cells. They add about 2 KB to a save.

## Ground updates

Footsteps and tree cover now reuse the building data. Only changes to the road layout or level trigger a new road texture. Unchanged land pixels skip the cubic resize and texture upload.

Median time in milliseconds for an update, over 32 calls per case in a 64 × 64 test settlement with 120 road entries and 65 other buildings. The same seeded heat and canopy changes were applied to each build. The resulting road and land texture checksums matched in every case.

| Update | Before | After |
|---|---:|---:|
| Footsteps | 26.7 | 9.4 |
| Road upgrade | 28.1 | 12.5 |
| Canopy | 32.5 | 8.8 |
| Unchanged land | 28.6 | 2.0 |

## A big window on a small graphics chip

A tester's laptop (Intel graphics, 60 Hz, window 2880 × 1704, Cameron Highlands, 80 people) showed 18 pictures a second of the whole village, 19 to 24 of its centre, 28 to 30 of the whole village in a window of 1280 × 720. **Nothing here was measured on a graphics chip**: below are draw calls and triangles, which are exact, and processor times of the released engine with a driver that draws nothing (a shared server of 2.1 GHz, two runs each, other programs beside it: differences under 2 ms mean nothing).

What a picture is made of, Cameron Highlands, 95 people, 1920 × 1136, before:

| What | Whole village | Middle (zoom 30) | Centre (zoom 16) |
|---|---:|---:|---:|
| Draw calls, and how many of them are the sun's shadows | 1,214 (344) | 1,306 (413) | 1,054 (352) |
| Triangles, and how many of them for the shadows | 3.05 M (1.20 M) | 2.89 M (1.18 M) | 2.51 M (0.96 M) |
| ... houses (calls with shadows; triangles with shadows) | 452; 1.12 M | 445; 1.10 M | 317; 0.83 M |
| ... people and what they carry | 259; 0.11 M | 267; 0.16 M | 374; 0.53 M |
| ... the ground | 141; 0.18 M | 115; 0.16 M | 65; 0.10 M |
| ... plants on it | 101; 1.17 M | 112; 1.00 M | 90; 0.69 M |
| ... trees beyond the land | 114; 0.31 M | 72; 0.26 M | 54; 0.23 M |
| ... the interface | 77 | 69 | 80 |
| Scripts, ms | 9.3, 10.1 | 10.7, 9.8 | 13.8, 12.9 |
| ... of these the people | 5.7, 6.3 | 6.9, 6.5 | 8.5, 8.3 |
| The engine's own work and the driver's front, ms | about 4 | about 8 | about 4 |

(The rows of the houses, people and so on were counted one kind at a time in another run, with people in other places, and leave out a few small things: they do not add up exactly. Lamps cost nothing by day: there is no light but the sun.)

So on the processor two thirds are scripts, most of them people, and a third is drawing. At 2880 × 1704 the 4.9 million points weigh most: drawn by a software renderer, the whole village took 5.1 to 6.2 s in full and 2.3 s painted at 0.62. Without the finish, the shadows or the interface it took no less than that measure can tell.

| After | Whole village | Middle | Centre |
|---|---:|---:|---:|
| Draw calls | 849 | 1,014 | 990 |
| Triangles | 2.59 M | 2.54 M | 2.41 M |
| A whole picture on the processor, ms (before: 13.2, 13.8 / 19.1, 17.9 / 17.4, 16.5) | 12.3, 11.6 | 16.6, 17.4 | 15.1, 16.7 |

- **Drawn together from far off** (zoom 27 and more; small parts of houses from 40): the ground in 4 pieces for 64, and its shadow always in 4; the trees beyond the land one draw a kind; door leaves, the shade under houses and their lamps' glow one a material (`far_town.gd`). The same picture to within 2 of 256 steps, the lamps' glow at dusk to within 19.
- **Tea** has a plainer form from far off, as the trees have: 0.45 M triangles of 3.05 M. 0.4 % of the points differ by more than a tenth.
- **What is carried** throws no shadow from far off (0.06 % of the points), and kinds of animals that are not about take no draw.
- **Painted coarser** (`paint_pace.gd`): up to 2.6 million points as before, 1.0 to 0.84. Above that down to about 1.9 million painted (0.62 at 2880 × 1704); signs and letters stay at the screen's own size. A chip that names itself as a small one (Intel but not Arc, Radeon Graphics and Vega) begins there. Where it brings nothing it goes back to full size and stays for four minutes. Also when Fine was chosen by hand: then never Saver, but coarser.
- **A beat** on computers: when the rate stays between 30 and 36 with nothing left to take away, pictures are held to 30 (an engine limit of 31). Worked out for a screen of 60, a chip that takes 25 to 32 ms and one picture waiting: 58 of 100 pictures stayed longer or shorter than the one before, with the limit 24. From 36 up they are left as they come: 38 limps more (81), but a player would lose a fifth of the pictures. Exactly 30 can be better or much worse (0 to 73), and 34 leaves 49. A driver that keeps no picture waiting gives an even 30 by itself.

Left as they are: simpler forms of the houses (8 to 30 ms to make each, and useful only from far off); fewer poses for people a few points tall.

### Another picture quality in the middle of the game

Fine and Saver are drawn by other programs of the driver. They were all made in the one picture after the click. Real clicks, 960 × 600, software renderer, nothing kept from earlier:

| | Before | After |
|---|---:|---:|
| The longest stop at the click, seconds | 11.2 | 3.8 |
| From the click to playing on, seconds | 11.2 | 32 (the kite flies, and it says how long) |
| A second click 1.5 s later | waits, and turns it back | goes nowhere |

Longer in all, because what the next dusk needs in Saver is made too; that used to stop the picture then. A software renderer also needs 0.4 s for each picture of the kite, a graphics chip does not. Going back to a quality already seen in this game needs no screen; on a machine so slow that the first start could not prepare all of it (here 20 of 93 kinds) that still stood still for 4.9 s. The flowers of a feast, which Saver used to take away, stand there too: 3 draw calls and 20,000 triangles at 92 plants.

## Download and picker

The Web pack went from 27,834,852 to 25,034,716 bytes. The full zipped Web export went from 36,116,137 to 33,316,542 bytes using the same export templates and baked thumbnails. All 11 original 600 × 430 WebP pictures decoded to the same pixels as the previous Godot textures. The picker decodes one on opening and keeps visited cards until the picker closes. First visits still pay the cost of decoding one picture.

## Repeat the checks

Run from the repository root with Godot 4.6.3. The first test covers clearing and regrowth, off-screen shadows, ground updates and both picture pickers. The two visual runs require a graphics display and print draw and primitive counts.

```sh
godot --headless --path game --import
godot --headless --path game --script ../tools/test_rendering.gd -- --fresh --seed=835
godot --path game --rendering-driver opengl3 --audio-driver Dummy --resolution 896x504 --fixed-fps 60 --script ../tools/test_rendering.gd -- --fresh --bench=1 --seed=835 --compare --demo=start --wild=1
godot --path game --rendering-driver opengl3 --audio-driver Dummy --resolution 896x504 --fixed-fps 60 --script ../tools/test_rendering.gd -- --fresh --bench=1 --seed=835 --compare --demo=city --wild=0
```

The software renderer measures rendering work and checks images. Device frame rates remain unverified. The next useful measurement is the 95th percentile frame time on a phone during a long forest pan and a crowded night market, with the same quality settings and the device warmed up.
