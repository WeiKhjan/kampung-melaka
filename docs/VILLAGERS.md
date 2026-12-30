# Kampung Malaysia · Villagers of the trading port

The game imagines a village in the time of the Melaka Sultanate. The two supplied images are later references. The dock print suggested how two people balance one load, the different hat shapes and the rolled trouser hems. The meal photograph suggested the gestures of lifting a bowl, sharing a small table and tying hair back. The characters keep the village’s full hairlines, cloth ties and miniature proportions. The hats use the same pandan weave as the existing farmer’s hat.

These are fictional neighbours. The names below describe visual details, and players can still give residents any job the game allows. A community includes many different traditions. The colour combinations, everyday accessories and poses are artistic choices.

| Community | New looks in model order | What to look for |
| --- | --- | --- |
| Chinese | Pointed hat, indigo jacket, broad brim, sewing kit, twin buns | Two bamboo-pole carriers share a rope-slung crate while a ship is docked. A glazed bowl and chopsticks appear with the new outfits at meals. |
| Malay | Scribe, boatman, weaver, gardener | A folded headcloth with a gold accent, rolled papers, a coiled line, spools and a flower basket. |
| Indian | Dyer, spice seller, indigo sari, jasmine braid | A wrapped headcloth, lidded spice jars, contrasting sari borders and a trail of small white flowers. |
| Kadazan-Dusun | Pepper grower, folded headcloth, rice harvest, orchid | Baskets of pepper and grain, red and gold folds, dark cloth and a turquoise flower. |
| Iban | River traveller, rattan gatherer, weaver, beadwork | A coil of line, cut cane, thread spools, beaded bands and silver details. |

## Sources and interpretation

The National Library Board articles below are available in [BiblioAsia’s public text archive](https://github.com/isomerpages/nlb-biblioasia/tree/737a2e6c98d4317d3a7d0934304f7b76817dd05e). They cover different times and places. The historical context informs individual details and cannot date an entire outfit to the 15th century.

- **Chinese communities.** Jaclyn Teo’s [study of migration and occupations](https://biblioasia.nlb.gov.sg/vol-6/issue-1/apr-2010/singapore-chinese-dialect-occupation/) discusses the jobs created by Singapore’s 19th-century trade, migration networks and work in garment making and other crafts. [Babas and Nonyas](https://biblioasia.nlb.gov.sg/vol-2/issue4/jan-2007/baba-nonya-peranakan-chinese/) provides context for links with Melaka. The existing Baba, Nyonya and Ming characters keep their own designs.
- **Malay communities.** [Malay scribes](https://biblioasia.nlb.gov.sg/vol-9/issue-1/apr-jun-2013/writing-malay-scribes/) inspired the scribe’s travel case. The description of gold and silver thread in [Malay-Muslim wedding textiles](https://biblioasia.nlb.gov.sg/vol-17/issue-2/jul-sep-2021/malay-weddings/) informed the small glints on woven fabric. Wedding attire remains distinct from everyday clothes.
- **Indian communities.** [Indian migration into Malaya and Singapore](https://biblioasia.nlb.gov.sg/vol-3/issue3/oct-2007/indian-migration-british-malaya-singapore/) describes trading contacts before the British period. In [Life Lessons in a Chetty Melaka Kitchen](https://biblioasia.nlb.gov.sg/vol-14/issue-4/jan-mar-2019/life-lson-chetty-m-k/), the use of butterfly pea flowers to colour food suggested a deep blue for the palette.
- **Sabah.** W. H. Treacher’s [British Borneo](https://www.gutenberg.org/ebooks/27547) mentions pepper cultivation among Dusun growers in Pappar, Kimanis and Bundu. One basket draws on that account. Other details continue the game’s harvest and rice-growing theme.
- **Sarawak.** Edwin Herbert Gomes’s [Children of Borneo](https://www.gutenberg.org/ebooks/27801) describes basket making, split cane mats, yarn and weaving. These materials informed the carried tools. The two Borneo texts are colonial accounts with dated terminology. Their descriptions of specific materials have limited scope. Ceremonial designs and sacred motifs require community guidance.

## Finding and testing the characters

New adults use the least represented outfits for their community and gender. The original appearance numbers 0–2 remain stable in saved villages. New appearances start at 3. Children and elders keep their existing catalogues. A few jobs temporarily use specialist clothing. Festival extras and visitors on dry routes also draw from the larger catalogue.

Each outfit uses a single cached skinned mesh with the game’s usual distance detail levels. The dock scene adds two visiting characters, one pole and one crate. It runs while a trading ship is moored and the pier is on screen. It has no effect on stocks, jobs or population.

## Working dress and outfit sets

Fishing, hunting and washing tin are done in the dress of the trade. A woman at these trades is a woman in working dress: the kain hitched to the knee and tucked in at the hip, a short jacket with the sleeves pushed up, and the hair knotted and kept out of the sun under a cloth tied at the nape (the jetty and the mine, where some wear the palm-leaf hat pushed back over it). The huntress is known from the hunter at a glance, from the front as from behind: her kain goes to the calf, the pelt is knotted round her hips and not laid on the shoulders, her hair is one plait brought forward over the left shoulder and bound with red, and one hornbill feather stands at her temple where he has a topknot. She carries what the men carry, in the same hands: rod and creel, spear and quiver, pick or pan and the ore pouch. Everybody, men included, keeps the face and skin of their own community in the dress of a trade.

`game/scripts/outfits.gd` also holds the thirty **outfit sets** sold at the Cloth Stall (below): for the men and the women of each of the five communities a plain, a good and a fine one, each a garment with the headgear that belongs to it. Rank shows in the cloth, not the cut: a plain set is of undyed cotton (white, cream, warm brown) or bark cloth with one quiet colour, madder red, indigo or leaf green, at its border, sash or headcloth; a good one is dyed cloth with a second colour and simple headgear; a fine one is fine cloth with a richer drape and a better headcloth or ornament. Nothing is yellow, which was the ruler's colour: gold is a thread at hem, cuff and collar or a pin in the hair, never the cloth. There is no songkok, kebaya, head veil or queue, which all came later, and nobody wears anything on the head that belongs to another people.

| Set | Plain | Good | Fine |
| --- | --- | --- | --- |
| Malay man | undyed wrap and jacket, a plain headcloth rolled round the brow | striped dark wrap, flowered jacket, sash, a dyed headcloth with one point | silk wrap with a head panel, figured silk coat to the thigh, sash and keris, a silk headcloth with two points and one thread of gold |
| Malay woman | white wrap, plain jacket, hair knotted at the nape | coloured wrap with its head panel, flowered tunic to the thigh, a broad cloth over the shoulder, a flower by the knot | silk wrap, silk tunic to the knee piped with gold thread, a fine scarf over both shoulders pinned at the breast, a high knot with a gold pin and flowers |
| Chinese man | short crossed jacket and rolled trousers, a rope belt, the topknot tied in cloth | dark pleated gown with a crossed collar, round black net cap | figured silk gown with a sash and a jade ring, a tall four-cornered cap of black gauze |
| Chinese woman | plain crossed jacket and long skirt, a bun tied in cloth | dyed jacket, pleated skirt, a bun with one pin | figured silk jacket and skirt with a woven hem, a high bun with gold pins |
| Indian man | white waistcloth to the calf, bare chest, a small turban of the same cotton | bleached cloth with a woven border, a dyed cloth over the shoulder, a white turban with its end hanging | a merchant's long muslin robe with a patterned sash, gold earrings, a great turban, white or red |
| Indian woman | one plain cotton cloth, wound and drawn over the shoulder, a long braid | a dyed drape with a border of another colour, glass bangles and beads, the braid coiled low with jasmine | a fine drape with sprigs and a line of gold, gold bangles and anklets, jasmine, flowers and a jewel at the parting |
| Kadazan-Dusun man | bark-cloth wrap and open vest, a cord of fibre, a bark band round the hair | indigo wrap to the knee and a close sleeveless jacket, rattan coils at the waist, a dark headcloth wound and knotted at the side | deep indigo with a banded hem, a red cloth across the breast, beads, brass armlets, the headcloth edged with red |
| Kadazan-Dusun woman | bark-cloth wrap and chest cloth, a bark band, the hair knotted | indigo wrap to the knee and chest cloth, red and black rattan coils, a dark cloth tied over the hair | deep indigo with a banded hem, bead strings, a coil and a few rings of brass, the headcloth edged with red |
| Iban man | loincloth with hanging ends, bare chest, a plaited rattan band, rattan rings under the knee | dyed loincloth, a short sleeveless jacket woven in stripes, the working knife at the hip, a red headcloth with a standing end | patterned jacket and loincloth, shell armlets and bead strings, a plaited rattan cap with one pheasant feather |
| Iban woman | plain short skirt and chest cloth, a rattan band, the hair knotted low | skirt to the knee woven in stripes, a short sleeveless jacket, rattan rings, a red headcloth | jacket and skirt woven in bands, bead strings, shell bangles and a belt of shell discs, a beaded band and a shell comb in the high knot |

**What the sets follow.** The Malay and Chinese sets follow what eyewitnesses wrote of Melaka between 1433 and about 1518: an unsewn wrap and a short close jacket for everybody, a square headcloth for Malay men and a hair knot for the women; among the Chinese the short jacket and trousers of those who labour, the dark crossed gown, the round black net cap over the topknot, and for women a crossed jacket over a long skirt with the hair in a bun. Malay jackets and tunics are pulled on over the head and slit at the throat; a row of buttons down the front belongs to the later kebaya and shirt. The Indian sets follow the same witnesses on the merchants of the Coromandel coast (bare above the waist, white cotton below, muslin turbans) and of Gujarat (a long robe and a turban), and on women in one draped cloth.

**The Kadazan-Dusun and Iban sets are plain, period-safe sets and await a community adviser.** Nobody wrote down what the peoples of Borneo wore in the fifteenth century, so these six-and-six are built from what is oldest and commonest in later record and least likely to be wrong: bark cloth, plain and indigo-dyed cotton, the loincloth and the short sleeveless jacket, wrapped skirts, simple headcloths, rattan, shell, beads and a little brass. Left out on purpose: anything sacred or ceremonial (no pua kumbu designs or other ritual cloth, no ritual headdress, nothing of the bobohizan or the lemambang, no war dress, no hornbill feathers or war coats on the Iban sets, whose one feather is a pheasant's) and anything of later centuries (no black velvet with gold braid and coins, no silver belts, no peaked siga, no brass-ring corset, no tall silver comb-crown, no modern beaded collars). The patterns on the fine sets are stripes, bands and plain lozenges that carry no meaning. When a community adviser is found these sets are to be shown to them first, and replaced by what they advise.

All thirty are figures of their own, in three colourways that go with the three faces of a community, for adults and elders: one welded mesh each, hair and headgear in it, drawn like any villager. A set is only ever put on by its own people, and children keep their own dress. Headgear is cut so that every pose works in it: a load on the head stands on top of it, a hand on a shoulder pole passes it, and its wearer can lie down (the Chinese man's broad-brimmed hat gave way to the four-cornered cap for that).

**When work clothes win.** Somebody who owns a set wears it all day. Fishers, hunters, miners and shopkeepers keep working dress for the working day and put the set on when work is done, until they leave the house next morning; on a feast day of their own community they wear it all day. Clothes never change before the player's eyes: out of the picture, or with the camera far off, the person simply has the other clothes on; somebody the camera is close to walks home, goes in by the door and comes out changed. Nobody changes in the player's hand in walk mode, in an act of a feast, in the sick-bed, or with a load. The change is made on the same figure, so what is held, the mood and the seat stay; a set is still one welded mesh, drawn like any villager.

`tools/check.sh garb` checks all of this: that each of the thirty sets has a figure of its own for adults and elders in three looks and none falls back on another, that none is yellow (by the table and by the share of each figure that is yellow or gold), that the three grades of a community's men and of its women are told apart by their cloth, and that walking, running, carrying, sitting, sleeping, praying, dancing and paddling leave it one mesh of one surface. The portraits of all the sets are baked with the others when the game is built: 180 of them, 108 of which came with the Indian, Kadazan-Dusun and Iban figures. That made 680 pictures on 43 pages of sixteen (about 10.5 MB in all, about 1.6 MB of it new), and a page is only loaded when one of its pictures is asked for. To look at the figures: `--sheet="c:petani_f:0:idle:0.35:0.25:1:::melayu_f_good"` draws a Malay woman in her good set, and `--sheet="c:nelayan:0:idle:0.35:0.25:1::::cina_f"` a Chinese fisherwoman (the last two fields of a `c:` item are the set and whose face it is). `s:` (a film strip of one animation) takes the same two fields at its end, `g:petani_f:air:head:1:walk:0.3:0.25:melayu_f_fine` shows a load carried in a set, `--pack=0.55` stands the figures of a sheet closer together and `--rows=4.5` sets how far its rows are apart. `--demo=city --check=garb --shot=<file> --pick=street` pictures an evening before the Palace with thirty neighbours of all five communities in their sets.

## The Cloth Stall

At the Cloth Stall (`gerai_kain`: 80 timber, 80 gold, 10 hewn timbers, Palace level 3, one keeper) people buy their outfit set. The rules are in `cloth_stall.gd`, the visit itself is the market's (`market.gd`): the stall only has other steps.

- **Which set.** One length of cloth makes one set: plain cloth a plain one, dyed cloth a good one, fine cloth a fine one, for 6, 10 or 24 gold to the treasury. Dyed and fine cloth go first; of the two a customer takes the one least worn by the men or women of their community. A plain set goes only to somebody whose everyday dress is as plain (`Outfits.as_plain`: no more than one of its three colours is dyed), so nobody gives up a handsomer dress for it, and its owner changes it for a better one as soon as there is dyed cloth (not on the same day, and never what the player chose for their own villager). A good or fine set they keep, and only before a great feast of their own community buy another, as good or better, if theirs is six days old or more.
- **Who.** Adults and elders of the kampung, in the evening. Heroes, warriors, clergy, visitors and children do not buy. Whoever grows up gets a first set from the stall, as a gift, if it has cloth: a dyed or a fine one if it can.
- **Fine cloth** (`kain_halus`) lies only at the stall: it is in no store, has no price and is not traded. With a Harbour and a ship in, the keeper walks two bolts of dyed cloth to the trader and comes home with one of fine cloth, once for a ship. The stock changes when the keeper is home again.
- **The beats.** Keeper: UNROLL, MEASURE (elbow to fingertip, three times), OFFER (a folded headcloth on both palms). Customer: pay, a step behind the hanging cloths, where the figure is changed unseen, then TIE ON and SHOW. Everybody ties their own headcloth or pins their own hair: the counter stands between them and the keeper, who never touches a customer's head. A neighbour who passes within the next minute may say something nice, once.
- **Well dressed** adds 0 to 5 happiness by the share of adults in bought sets (a fine one counts 1, a good one 0.7, a plain one 0.4). It is never below nothing, and without a stall there is no line about it.
- **Saves** keep the day each set was bought (`dress`), and only once somebody has bought one. In a Cabaran run there is no stall and none of this.

To look at it: `--stall=<step>[:how far][,plain,dyed,fine]` with the steps `look`, `unroll`, `measure`, `offer`, `tie`, `show`, `stock`, `week` (seven days lived, the same people before and after), `eve`, `ship`, `worn`, `panel`, `who` (a villager's card) and `card` (the choice in walk mode). `tools/check.sh dress` checks it all.

## The walking sticks of the old

Old people walk with a stick: women and men of every community, in everyday dress, in working dress and in every outfit set. About three in four have one and a few stay sprightly without; which of them, and which stick, hangs on the person's own number (the one that goes into the save), so it never comes and goes with the hour or the clothes. There are four sticks, each a thing for the hand like any other and sized to the hand of the figure: one with a crooked handle, a branch as it grew, a staff of bamboo, and a dark carved one capped and shod with brass that goes with a fine set. An old hunter at work leans on the spear instead, and the old Iban leaves his blowpipe at home for the stick.

**The walk.** The stick is led by its tip. It is set down with every second step, together with the foot of the other side, and stands where it was set while the walker passes over it; the hand stays on the handle, as high above the tip as the stick is long, and the body leans on it a little. Then it swings forward clear of the ground. Somebody with a stick takes fewer, longer-lasting steps and never scurries, and in the player's own kampung goes at 0.86 of a walk (`Agents.STICK_PACE`); a Cabaran run keeps the old pace, so that it plays as it always did. Standing, the stick is planted before the right foot with the other hand behind the back; now and then there is a pause to lean on it with both hands. Listening and laughing in a talk, both hands rest on it; the one who talks keeps one hand free. The nod of greeting is a bow over the stick. Sitting, on a bench or on the floor, it lies across the knees. In a hurry it is carried, the tip clear of the ground.

**Where the hands are needed** the stick is put by and is not in the picture, as every other thing a villager owns is: at meals, at work, with a load on the shoulder, the head or a pole, at prayer, in the acts and dances of a feast, asleep and in the sick-bed, paddling, in the deeds of walk mode, and in the greetings that take both hands (the salam, the fist in the palm, the palms together, the blessing and the kissed hand). It is never held in the other hand or tucked under the arm: either it is in the right hand, on the ground or across the knees, or it is away. Portraits show the person without it. Grown people and children are as they were.

`tools/check.sh garb` checks it: the share of old people with a stick for the women and the men of each community, the same people in every set and the carved stick with the fine one; that in a walk the tip stays on the ground and does not move while it stands and the hand stays on the handle; that the stick is in the hand in the poses that keep it and away in the others; and that nobody grown or small has one. `--demo=city --check=garb --shot=<file> --pick=sticks` pictures old people of all five communities walking in the street, two of them stopped to talk.

## Small Stage performances

At palace level 3, build the **Small Stage** under **Decor → Landmarks** for 80 wood and 60 gold. Tap a completed stage and choose **Stage programme**. The village clock pauses for two rounds. Tap the picture to return early. Existing stages in saved villages work too.

These short scenes are original interpretations for the miniature stage. The village calendar brings a visiting pair to one available stage from morning to evening on the corresponding festival days. Other stages can host the pair on request.

| Festival | What to watch for |
| --- | --- |
| Hari Raya | The partners trade heel taps and flick gold-edged handkerchiefs in a joget. |
| Chinese New Year, Chap Goh Mei and Mid-Autumn Festival | The red lanterns rise in turn. The tassels follow a beat behind. |
| Deepavali | The dancers bow with both hands supporting little clay oil lamps. |
| Kaamatan | The Sumazau pair opens their arms in a wave from shoulders to wrists. |
| Gawai | A spring from bent knees and a reply with rolling wrists draw on Ngajat. |

The pair shares a clock and skips posing off screen. Only the requested close-up uses an extra shadowless light, and low graphics mode leaves it off.

## Checks

Run these commands from the repository root with Godot 4.6. The last command needs a display.

```sh
godot --headless --path game --import
godot --headless --path game --script ../tools/test_models.gd
godot --headless --path game --script ../tools/test_motion.gd
godot --headless --path game --script ../tools/test_rendering.gd -- --fresh --seed=835 --site=8
godot --path game -- --fresh --sheet="c:cina:3,cina:4,cina:5,cina_f:3,cina_f:4;c:petani:3,petani:4,petani_f:3,petani_f:4;c:india:3,india:4,india_f:3,india_f:4;c:kadazan:3,kadazan:4,kadazan_f:3,kadazan_f:4;c:iban:3,iban:4,iban_f:3,iban_f:4" --shot=people.png
```
