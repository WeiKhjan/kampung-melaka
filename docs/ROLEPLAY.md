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
| `game/scripts/hayat.gd` | the crossroads and promises in every villager's life |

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
| `do` | `"serve"` a meal from the place's shelves, `"trade"` the ship's bargains, `"about"` the building's story, `"crew"` a talk with whoever works there |

At places of worship and graves, keep to respectful things: sweeping, preparing a feast, a moment of quiet. Do not make
prayer into a game move.

## A whole new kind

Add a list to `Deeds.KINDS` and name it in the building's line with `"kind"`. Every later building of that sort can use it.

## The rest of a new building

Role play is taken care of; these are the usual steps, for completeness:

- `data.gd`: the line in `B`, the id at the end of `ORDER`
- `lang.gd`: `b_<id>` (name) and `d_<id>` (description), in three languages
- `models.gd`: a line in `mesh()` that builds the model
- if it has workers: a routine in `Life.WORK` (`life.gd`), which also brings "Lend a hand"
- nice to have: a story in `cards.gd`, lines `job_<id>` in `talk.gd` (without them its workers use general ones), guests' places in `Agents._spots`

## Checking it

```bash
godot --headless --path game --audio-driver Dummy -- --fresh --demo=city --check=deeds --shot=/tmp/x.png --wait=2
```

It takes under a minute and ends with `DEEDS all well`, or with a line starting `bad:` for each slip: a building with
nothing to do, a misspelt animation, sound, picture, condition or good, a text not in three languages, a character the
game's font does not have. It then walks about the town, does deeds, talks, gives presents and runs errands. The
automatic build runs it too.

**About the font:** `game/assets/fonts/ui.ttf` holds only the characters the game uses. After writing new Chinese text,
run `tools/make_font.py` to rebuild it, or choose words from characters that are already there.

To look at it: `--demo=town --ui=place --pick=<building id>`, or `--ui=talk`, `--ui=errand`, `--ui=me`.
