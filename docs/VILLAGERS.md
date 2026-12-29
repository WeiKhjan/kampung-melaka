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

Fishing, hunting and washing tin are done in the dress of the trade. A woman at these trades is a woman in working dress: the kain hitched to the knee and tucked in at the hip, a short jacket with the sleeves pushed up, and the hair knotted and kept out of the sun under a cloth tied at the nape (the jetty and the mine, where some wear the palm-leaf hat pushed back over it), or drawn back to a knot behind the crown with a band round the brow and one feather (the hunters). She carries what the men carry, in the same hands: rod and creel, spear, quiver and pelt, pick or pan and the ore pouch. Everybody, men included, keeps the face and skin of their own community in the dress of a trade.

`game/scripts/outfits.gd` also holds the thirty **outfit sets** of the cloth trade to come: for the men and the women of each of the five communities a plain, a good and a fine one, each a garment with the headgear that belongs to it. Nobody can get one in play yet. The sets follow what eyewitnesses wrote of Melaka between 1433 and about 1518: an unsewn wrap and a short close jacket for everybody, a square headcloth for Malay men and a hair knot for the women, and rank shown in the cloth, not the cut; among the Chinese the short jacket and trousers of those who labour, the dark crossed gown, the round black net cap over the topknot, the round brimmed hat, and for women a crossed jacket over a long skirt with the hair in a bun. Nothing is yellow, which was the ruler's colour, and there is no songkok, kebaya, head veil or queue, which all came later.

| Set | Plain | Good | Fine |
| --- | --- | --- | --- |
| Malay man | undyed wrap and jacket, a plain headcloth rolled round the brow | striped dark wrap, flowered jacket, sash, a dyed headcloth with one point | silk wrap, coat to the thigh, sash and keris, a silk headcloth with two points and a gold edge |
| Malay woman | white wrap, plain jacket, hair knotted at the nape | coloured wrap with its head panel, flowered jacket, a scarf over the shoulder, a flower by the knot | silk wrap, gold-trimmed jacket, a fine scarf pinned at the breast, a high knot with a gold pin and flowers |
| Chinese man | short crossed jacket and rolled trousers, a rope belt, the topknot tied in cloth | dark pleated gown with a crossed collar, round black net cap | silk gown with a sash and a jade ring, round brimmed hat with a bead and a chin cord |
| Chinese woman | plain crossed jacket and long skirt, a bun tied in cloth | dyed jacket, pleated skirt, a bun with one pin | silk jacket and skirt with a woven hem, a high bun with gold pins |

These twelve are figures of their own, in three colourways that go with the three faces of a community, for adults and elders. The eighteen sets of the Indian, Kadazan-Dusun and Iban communities are written down in the table with their garments and headgear and have no figure yet: until they do, somebody who owns one is seen in their everyday dress. A set is only ever put on by its own people, and children keep their own dress.

**When work clothes win.** Somebody who owns a set wears it all day. Fishers, hunters, miners and shopkeepers keep working dress for the working day and put the set on when work is done, until they leave the house next morning; on a feast day of their own community they wear it all day. Clothes never change before the player's eyes: out of the picture, or with the camera far off, the person simply has the other clothes on; somebody the camera is close to walks home, goes in by the door and comes out changed. Nobody changes in the player's hand in walk mode, in an act of a feast, in the sick-bed, or with a load. The change is made on the same figure, so what is held, the mood and the seat stay; a set is still one welded mesh, drawn like any villager.

`tools/check.sh garb` checks all of this. To look at the figures: `--sheet="c:petani_f:0:idle:0.35:0.25:1:::melayu_f_good"` draws a Malay woman in her good set, and `--sheet="c:nelayan:0:idle:0.35:0.25:1::::cina_f"` a Chinese fisherwoman (the last two fields of a `c:` item are the set and whose face it is).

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
