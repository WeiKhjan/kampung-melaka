# Cabaran: the short run

Kampung Malaysia can be played two ways. The title screen offers both.

| | **Santai** (cozy) | **Cabaran** (challenge) |
|---|---|---|
| Length | no end | two or three game days, 10 to 30 minutes |
| Goal | whatever the player likes | a fixed list of tasks, against the clock |
| Losing | nothing is ever lost | the hungry and the homeless leave; the run is lost when time runs out |
| Trouble | tigers and pirates wait until the kampung keeps guards (or never come) | they come from the first night |
| Reward | the kampung itself | a medal, a best time, and a trophy building for the cozy kampung |

The two never touch each other: a run has its own save, and the player's kampung is exactly as it was when they come back.

## One run

1. **Pick a challenge.** Five cards, each in a place of its own (five of the seven places). Each shows its twist, the medals won, the best time and its trophy.
2. **Read the brief.** The world stands still: the tasks in order, the three medal times, the prize. The clock starts with the button.
3. **Play.** The chip under the top bar shows the best medal still to be had and the time left for it, then the task at hand. A tap opens the whole list. Tasks are passed in order and paid at once; one that is already met when its turn comes is passed immediately, so building ahead loses nothing.
4. **Finish.** The last task stops the clock. The time decides the medal. After the bronze time the run is lost.
5. **Result.** Medal, time, best time, what was unlocked; then *again*, *another challenge* or *my kampung*.

A run that is left (Settings → Leave the run, or closing the game) waits, with its clock stopped, until the player goes back into it. Starting another challenge gives it up.

## What makes it harder and faster

Every run:

- **Fuller stores at the start** (160 rice, 280 timber, 140 gold), so the first minute is spent building, not waiting.
- **Newcomers arrive twice as fast**, and **everybody works a quarter faster** and **eats a quarter more**.
- **Nobody is easy-going.** A kampung without food or beds loses people, and population tasks can slip back.
- **Tigers and pirates do not wait** for a watchtower or a silat ground.
- **The land is a third larger than the one the tasks were timed on**, so in a run people walk a third faster and a load of timber is a third bigger (`Cabaran.RULES`, `"walk"`; `Game.load_mult`). The cozy kampung keeps its own pace.
- **A kill comes home whole**, in one load, and the raiders are always pirates: the carcass that is cut up over several trips and the landing parties with muskets belong to the cozy kampung.
- **Nights pass quickly** whatever the setting says. The clock is game time, so the speed buttons and the quick night change how long a run takes to play, not its result.

Each challenge adds one rule of its own:

| Challenge | Place | Its twist | Ends with | Trophy |
|---|---|---|---|---|
| **Lumba Pelabuhan** (Harbour Race) | Kuala Melaka | from the second night on, pirates land every night for the gold | a harbour, two trades, 450 gold in the chest | Rumah Api (harbour beacon) |
| **Dingin Gunung** (Cold Mountain) | Kinabalu | everyone eats 60 % more, and rice grows badly | palace level 3 and 30 villagers | Taman Rafflesia |
| **Dapur Monsun** (Monsoon Kitchen) | Langkawi | the monsoon breaks on the second morning | 80 cooked meals, happiness 64, 28 villagers | Tugu Helang (eagle monument) |
| **Malam Harimau** (Tiger Nights) | Taman Negara | a tiger comes every night | two tigers driven off, 26 villagers | Tugu Harimau (tiger monument) |
| **Tiga Kaum, Satu Sungai** (Three Peoples, One River) | Rajang | the river floods on the second morning | three communities, happiness 66, 28 villagers | Tempayan Naga (dragon jar) |

## Medals and trophies

- **Gold, silver, bronze** by the game time at the last task, the same for every challenge (`Cabaran.MEDAL`): gold within 18:45, before the kampung goes to bed on the second day; silver within 29:15, by the end of work on the third; bronze within 36:00, three days to the minute. So gold means finishing before the second night's trouble, and no festival falls inside a run (the first one is on day 4).
- The task lists were cut to those times with the auto-player. The land is larger now than the one they were first timed on, so a run has rules of its own for it (see above) and the auto-player was taught to fill a bare larder first and to save up for a tin mine and for the chest of gold: over four seeds each it wins all five. The build replays all five and fails on any script error; a run the auto-player loses there is reported as a warning, because its pace depends on the machine.
- Each challenge has **one trophy building**. Bronze unlocks it in the cozy kampung's build menu (Decorations → Trophies); silver and gold each open a finer look of it. One of each may stand.
- **Astaka Juara**, the champions' pavilion, belongs to all five: bronze in every challenge unlocks it, silver in all its second look, gold in all its third.
- The medals are kept apart from every kampung, so starting over does not lose them, and they travel inside the kampung's save to another device.

The reasons to play again: a better medal changes how the trophy looks; the best time is on the card; five different maps ask for five different openings.

## Where it lives in the code

| File | What |
|---|---|
| `game/scripts/cabaran.gd` | the five challenges (`ALL`), the rules of every run, the clock, the end |
| `game/scripts/piala.gd` | medals, best times, which trophy looks are open |
| `game/scripts/run_ui.gd` | picker, brief, clock chip, result card |
| `game/scripts/models_trophy_a.gd`, `models_trophy_b.gd` | the six trophy buildings, three looks each |
| `game/scripts/save_file.gd` | `slot`: the run's own files beside the kampung's |
| `game/scripts/game.gd` | `run`, `rule()`, `tasks()`: the few places where a run changes the rules |
| `game/scripts/main.gd` | `go_run()`, `go_home()`, `--run=<challenge>` for the auto-player |
| `game/scripts/demo.gd` | the auto-player (`--run=<challenge> --bot=2300`), and `--ui=cabaran…` for pictures of the screens |
| `tools/test_cabaran.gd` | checks of the tables, the rules, the saves and the unlocks |

To add a challenge: one entry in `Cabaran.ALL` (and its name in `ORDER`), a trophy in `data.gd` and `ModelsDecor.CATALOGUE`, and its words in `lang.gd` (`cab_<id>`, `cab_<id>_twist`, `b_<trophy>`).

## Not in this version

- **No online ranking.** Times are compared with the player's own best only.
- **No daily challenge** and no cards drawn before a run.
- The medal times come from the auto-player, not from people playing; expect to tune them.
