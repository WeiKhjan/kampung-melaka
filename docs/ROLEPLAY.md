# Role play: how a building gets its interactions

When the player walks about as a villager, a button with the building's picture appears next to any building with
something to do. The list behind it is **data**, not code. So a new building can be played with from the day it is added.

| File | What it holds |
| --- | --- |
| `game/scripts/deeds.gd` | what can be done at each building (this is the one you edit) |
| `game/scripts/bonds.gd` | the player's own villager, friendship, errands, what is saved |
| `game/scripts/parley.gd` | what people say in a talk |
| `game/scripts/meet.gd` | the panel |
| `game/scripts/walk.gd` | walking there and playing it |
| `game/scripts/eyes.gd`, `eye_walk.gd`, `eye_sky.gd` | the walk seen out of the villager's own eyes (see "Out of their own eyes" below) |
| `game/scripts/tutor_walk.gd` | the guide that shows all this once the Palace is at level 2: a second course of steps for the hand of the first guide (`tutor.gd`), and when it comes |
| `game/scripts/hayat.gd` | the crossroads and promises in every villager's life |
| `game/scripts/boating.gd` | the boat: getting in, poling and sailing, stepping ashore (see "Out on the water" below) |
| `game/scripts/finds.gd` | what can be caught on a line and picked up off the ground (see "Catching and finding" below) |
| `game/scripts/felling.gd` | Clear Land by hand: beside jungle that may be felled the walked villager gets the button; one press is one round and one tree, through `Game.chop` as a woodcutter's last load (a child gathers sticks; not in Cabaran runs). It also leads every woodcutter's felling. `--check=fell` |
| `game/scripts/find_art.gd` | the picture of each of those kinds, and the thing that lies on the ground |
| `game/scripts/play.gd`, `play_wau.gd`, `play_congkak.gd` | the deeds that are played with one's own hands: the kite and the congkak board (see "Played, not watched" below) |

The two sides of role play know of each other: whom somebody was close to in their life so far is already a friend when the
player takes them on, a promise kept or broken is felt by the one it was about, and talks, meals and sitting down at a
building count toward what they have promised.

## The short answer

Every building gets, without a line of extra code:

1. **What suits every building** (`Deeds.EVERY`): talk with whoever works there, sweep up.
2. **What suits its kind** (`Deeds.KINDS`): a show, a shop, a field, a place of worship ...
3. **Its own deeds** (`Deeds.AT`), if you write some.
4. **Its story**, if it has a page in `cards.gd`.

It also takes part in **errands** ("could you look in at the ... for me?"), in the count of places visited, and in what its
workers say about their work.

The kind is worked out from the building's line in `data.gd`:

| The line has | Kind |
| --- | --- |
| `"kind": "..."` | that one (always wins) |
| `"pop"` | `house` |
| `"pour"` | `tavern` |
| `"faith"` | `worship` |
| `"rest": true` | `rest` |
| `"cat": "decor"` | `garden`, `statue` or `look`, by `"grp"` |
| `"serve": {"learn": ...}` | `learn` |
| `"serve": {"health": ...}` | `heal` |
| `"store"` | `store` |
| `"sell"`, or `"out"` with `emas` | `shop` |
| `"in"` | `craft` |
| `"cat": "guard"` | `guard` |
| `"serve": {"fun": ...}` | `show` |
| `"out"`, or `"cat": "food"` | `field` |
| nothing of all that | `look` |

The rows are tried from the top down. All the kinds one can name are the keys of `Deeds.KINDS`.

## Example 1: a cinema

In `data.gd`, a line in `B`, and its id at the **end** of `ORDER`:

```gdscript
"pawagam": {"w": 3, "d": 3, "cat": "town", "cost": {"kayu": 120, "emas": 100}, "unlock": 3, "workers": 1, "serve": {"fun": [0, 20, 30, 40]}},
```

`"serve": {"fun": ...}` makes it a `show`: one can already buy a seat, clap and cheer, peep behind the scenes, talk with
whoever works there and sweep up.

To give it something of its own, add to `AT` in `deeds.gd`:

```gdscript
"pawagam": [
	{"id": "poster", "icon": "eye", "name": ["看今晚的海报", "Look at tonight's poster", "Tengok poster malam ini"], "anim": "look_up", "secs": 7, "say": [
		["今晚的戏，看样子很热闹！", "Tonight's film looks like a lively one!", "Cerita malam ini nampak meriah!"]]},
	{"id": "watch", "icon": "fun", "name": ["看一场戏", "Watch the film", "Tonton wayang"], "anim": "watch", "secs": 16, "seat": "floor",
		"pay": {"emas": 4}, "joy": 0.6, "when": ["evening"], "say": [
		["大家一起笑，一起拍手！", "Everybody laughs together and claps together!", "Semua ketawa dan bertepuk bersama!"]]},
],
```

`watch` is also the id of a deed of the kind `show`, so this one takes its place. `poster` is new and is added.

## Example 2: a tourist centre

Nothing in the numbers says "tourists", so say it with `kind`:

```gdscript
"pelancong": {"w": 2, "d": 2, "cat": "town", "cost": {"kayu": 80, "emas": 60}, "unlock": 3, "workers": 1, "kind": "guide", "serve": {"fun": [0, 10, 15, 20]}},
```

It then has: ask what there is to see, study the map (now and then a page for the book), welcome the visitors, buy a keepsake.

The game's own Visitors' Lodge (`rumah_pelawat`) is placed this way. What its guides and the visitors do is not a deed
but the work of `tours.gd`: see the head of that file for routes, stops and the lodge's rules.

## What a deed can have

`id`, `icon`, `name`, `anim` and `say` are needed. The rest is optional.

| Key | Meaning |
| --- | --- |
| `id` | its name within the building |
| `icon` | a picture of `glyphs.gd`, or a good such as `"padi"` |
| `name` | `[中文, English, Bahasa Melayu]`, on the button |
| `anim` | any animation of the `anims_*.gd` files |
| `secs` | how long it takes (8) |
| `say` | what comes of it; one is chosen each time |
| `when` | conditions, all of which must hold: `work` (somebody is working), `crew` (somebody of the place is there), `day`, `evening`, `ship`, `dry`, `lvl2`, `lvl3`: greyed out, with the reason. `drinks`, `adult`, `child`, `own`: not shown at all |
| `spot` | done at a free guest's place of that sort (last word of a line in `Agents._spots`: `eat`, `shop`, `square` ...) |
| `at` | done at this point of the building's plan: `[x, z]` or `[x, z, degrees]` |
| `seat` | sitting: `floor` `side` `stool` `kneel` `squat` |
| `sound` | a sound of `sfx.gd` |
| `pay` | what it costs from the stores: `{"emas": 3}` |
| `get`, `joy` | goods and cheer it brings; once a day for each building, so tapping again earns nothing |
| `card` | `"tale"`: a page for the book, once a day |
| `play` | `"wau"` or `"congkak"`: it is played with one's own hands (a script that extends `Play`) instead of watched; `secs` is then only the longest it may last |
| `do` | `"serve"` a meal from the place's shelves, `"trade"` the ship's bargains, `"about"` the building's story, `"crew"` a talk with whoever works there |

At places of worship and graves, keep to respectful things: sweeping, preparing a feast, a moment of quiet. Do not make
prayer into a game move.

## A whole new kind

Add a list to `Deeds.KINDS` and name it in the building's line with `"kind"`. Every later building of that sort can use it.

## The rest of a new building

Role play is taken care of; these are the usual steps, for completeness:

- `data.gd`: the line in `B`, the id at the end of `ORDER`
- nothing for its line "needs → makes → who uses it": `chain.gd` works it out from the keys in `data.gd`. A building that handles no goods and serves no need gets a line in `Chain.OWN`; what else a good is for goes into `Chain.SAYS`
- `lang.gd`: `b_<id>` (name) and `d_<id>` (description), in three languages
- `models.gd`: a line in `mesh()` that builds the model
- if it has workers: a routine in `Life.WORK` (`life.gd`), which also brings "Lend a hand"
- nice to have: a story in `cards.gd`, lines `job_<id>` in `talk.gd` (without them its workers use general ones), guests' places in `Agents._spots`

## Catching and finding

Out of doors there are things to do with one's own hands: a line in any water, and things lying on the ground that are
laid out anew every dawn. The kinds are **data** too: a line in `Finds.KINDS`.

```gdscript
{"id": "kembung", "at": ["sea"], "rare": 0, "size": [15, 25], "get": {"ikan": 1}, "art": ["fish", "6f93a8", "e9ecdf", 1.0, 0.3, 0, 1],
	"n": ["甘望鱼", "Indian Mackerel", "Ikan Kembung"],
	"d": ["海峡边最家常的鱼……", "The everyday fish of the Straits …", "Ikan harian di Selat …"]},
```

| Key | Meaning |
| --- | --- |
| `at` | where: `sea`, `river`, `pond` (on a line), `shore`, `forest`, `field`, `bank` (on the ground) |
| `rare` | 0 common, 1 now and then, 2 seldom. On a line, the rarer the shorter the bite and the more pulls |
| `size` | from and to, in cm: only for what is caught on a line |
| `when` | the hours it is about: `day`, `dusk`, `night` (left out: always) |
| `season`, `rain`, `fruit`, `site` | only in that monsoon, after rain, in the fruit season, in those places |
| `shy` | a creature that flees from somebody who comes running: the stick must be pushed gently |
| `bug` | a small creature: its page is in that section of the book |
| `get` | what the kampung's stores gain |
| `art` | how it is drawn: a shape of `FindArt._sketch`, then colours and what that shape takes |
| `n`, `d` | its name, and one line that people here would say of it, in three languages |

A place without a pond keeps its pond fish in the river, and a place without a river (Pulau Langkawi) its river fish in
the lake, so that every kind can be come by wherever one settles (except the two that live only in some places).

The pace of it is a handful of numbers at the top of `finds.gd`: how long before a bite, how long it is on, how many
pulls, how much lies about each day.

```bash
tools/check.sh finds
```

ends with `FINDS all well`: every kind has a name, a line, a picture and a thing to lie on the ground; something bites
in every water at every hour; a villager picks things up, creeps up on a shy one, and fishes the sea, the river and the
pond from the wait to the catch; the book and the save hold it. Worth a run with `--site=2` (no river) and `--site=4`
(no pond) as well.

To look at it: `--ui=fishing --pick=river` (or `sea`, `pond`), `--ui=catch`, `--ui=ground --pick=shore`,
`--ui=book_finds`, and `--ui=book_finds --pick=sheet` for every picture at once.

## Played, not watched

Two deeds are little games: flying the kite at the wau stand and a round at the congkak board. A deed becomes one with
`"play": "<kind>"`; `Walk` then hands every frame of it to a `Play` (`play.gd`), which ends when the player has had
enough, when the game is over, or after the deed's `secs`. Nothing can be lost in either, and both end with a kind line,
the deed's cheer and a line in the villager's diary; congkak also brings its two players a little closer, once a day.
They run on the player's own seconds (`Walk.real`), the same at any speed of the game and while it is paused. One step
back (`Walk.back()`: Escape, or Back on a phone) ends the game with its word; a villager who leaves the kampung or a
player who sits back to watch takes the game off the screen (`Walk._put_away`, `Walk.follow`).

- **The kite** (`play_wau.gd`): the stick leans it into the wind; let go and it floats. Flowers drift by, and gliding
  through one rings the next note of a scale. The view steps back and looks up for the while and is given back after.
  Speed, the reach of a flower, the length of the tail and the hum of the bow are numbers at the top of the file.
- **Congkak** (`play_congkak.gd`): five holes a side with four seeds, a house at either end, against one's wife or
  husband, else the closest friend, else whoever is nearest. Tap a hole and its seeds are sown one by one; the last seed
  in one's own house gives another go; in an empty hole of one's own it brings home what lies across. Holes worth
  tapping glow. The other plays quickly and not too cleverly (`_their_move`).

A new one: a script that extends `Play`, a line in `Play.make()`, its name in `Play.KINDS`, and `"play"` in the deed.

```bash
tools/check.sh games
```

ends with `GAMES all well`: the kite goes up, follows a thumb on the screen without leaving the picture, rings at a
flower, floats when let go, is wound in with a kind word and comes down dry when it rains; a round of congkak is played
to its end by taps on the holes with every seed accounted for, another is left half way; and children still fly kites
and sow seeds by themselves. To look at them: `--ui=flying` (`--pick=0.5,-0.6` leads the kite) and `--ui=sowing`
(`--pick=4`: after four moves).

## Out on the water

A sampan lies at the bank nearest the palace. One gets in there, or at any building in `Solid.ON_WATER` (jetty, landing,
harbour). Where it can go is asked of `Terrain.water_dist`, so a new place needs no list of its waters. What stands in the
water must be told to it: rocks and moored boats go into `Terrain.snags` (`_skerries` and `_moor` do so), stones that only
slow it into `Terrain.stones`. A new building on the water goes into `Solid.ON_WATER`, and the boat keeps clear of it.
Speeds, turning and the size of water that is worth a boat are numbers at the top of `boating.gd`.

`--check=sail` (with `--site=0` to `--site=10`) steers it to the far end of the water, about at random, ashore and home.

## Out of their own eyes

The eye among the buttons of a walk (V, and the Back button or Escape to leave) shows the world as the walked villager sees it. The same
camera is used: `CamRig.refresh` asks `EyeWalk.place`, which makes a real lens of it. `CamRig.spin` turns with the look, so whoever
asks `CamRig.toward()` or `flat()` is told the truth; `Eyes.was` keeps the angle of the usual view, and `EyeWalk._switch` gives
everything back. Between the two lies a veil in the colour of the air for a fifth of a second.

- `eyes.gd` is what the rest of the game may ask: `Eyes.on`, `at`, `way`, `who`, `sees(point, size)`, `size(point)`, `reach()`. Whatever works
  out from the flat camera what is in the picture (`cam.size`, `rig.zoom`) has to ask there while `Eyes.on`.
- `eye_walk.gd` is the way in and out, the head, the fingers and the height of the eyes. `STAYS` lists what one can do (`Walk.act`) and go on
  looking out of one's eyes. **A new deed needs nothing**: anything not on that list, and every game played with the hands, has the usual
  view, and the eyes come back when it is over.
- `eye_sky.gd` and `sky_dome.gdshader` are the sky with its horizon, the haze that takes the land before it ends, and how far shadows reach.
- **Plants** have three forms at once then, each by its own distance (`PlantBatches.forms`, `_from_eyes`).
- **Shaders** tell the real lens by `PROJECTION_MATRIX[3][3] < 0.5`. One that needs the way to the eye has to work it out from
  `CAMERA_POSITION_WORLD` in that case.
- **Models** are drawn from both sides then (`MB.both_sides`), since the undersides of roofs were never made.

`tools/check.sh eyes` goes in and out, looks round, walks through the town, does a deed and talks. The usual view must afterwards be
exactly what it was.

## Room for whoever is walked

- **Always seen:** `SeeThrough` lets trees and roofs step aside for the one who is walked at every distance one can walk at; what
  still covers them (`Outline.barred`) is answered with a line round the hidden part only.
- **Slender things:** `Posts` reads the poles of a feast and the posts of a building off what is drawn. `ElbowRoom` keeps heads and
  hats out of them (only the picture moves, never the place where somebody stands), and `Walk._drive` goes round those of a feast.
- **Mats and cloths:** whatever `Festival.prop` lays flat on the ground goes through `Turf.spread`: no grass comes through it, and
  all of it stands again when the thing is taken away. What is laid down in another way calls `Festival.Act.clear`.
- **Places for lookers-on:** `Crowd.place` (round the scene, 0.5 apart, in no shrub, no wall and no pole). In a Cabaran it is as it
  was, so that seeded runs end the same.

`tools/check.sh ways` plays all of it; `--ways=seen`, `plot`, `mat`, `wall`, `banner`, `rain` and `feast:<id>:<hour>` with `--shot=`
take a picture.

## Checking it

```bash
tools/check.sh deeds
```

It takes under a minute and ends with `DEEDS all well`, or with a line starting `bad:` for each slip: a building with
nothing to do, a misspelt animation, sound, picture, condition or good, a text not in three languages, a character the
game's font does not have. It then walks about the town, does deeds, talks, gives presents and runs errands. The
automatic build runs it too.

**About the font:** `game/assets/fonts/ui.ttf` holds only the characters the game uses. After writing new Chinese text,
run `tools/make_font.py` to rebuild it, or choose words from characters that are already there.

To look at it: `--demo=town --ui=place --pick=<building id>`, or `--ui=talk`, `--ui=errand`, `--ui=me`.
