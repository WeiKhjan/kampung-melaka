# Everyday manners in the kampung

What the villagers do when two of them meet, and where it comes from. The code is `game/scripts/customs.gd` (who keeps
which custom with whom) and `game/scripts/anims_customs.gd` (how it is done); `--check=customs` holds both to this page.

The game is set in the age of the Malacca Sultanate. Most descriptions of manners that can be found are of the last
hundred years, so every custom below is marked:

- **old**: attested for the region long before modern times, or by its own old texts;
- **living**: described for these communities today, with nothing known that speaks against it for that time;
- **kept simple**: sources disagree or are thin; the mildest common form is shown, and said so.

Nothing here is a rite of worship. No prayer, no prostration: a greeting, a cup, a plate, a blessing by one's
grandmother.

## What is used

| Custom (id) | Who with whom | How it is done in the game | Mark | Sources |
|---|---|---|---|---|
| **Salam cium tangan** (`cium`) | A Malay child with a parent, grandparent or any Malay elder. A grown son or daughter with their own elders; outside the family only man to man and woman to woman. | The younger one begins: both hands go out, the body leans in. The elder gives the **right** hand, held low for a child. It is taken in both hands, the head is bowed until the nose rests on it, eyes shut, a breath long. The elder's free hand rests on a child's bowed head; with a grown son or daughter it closes over their hands instead. A word of blessing. Then the younger one's own right hand goes to the heart. Never a full bend to the ground: it must not look like prostration. | living; hand-kissing of elders and teachers is old across the Malay world | [1] [2] [3] [4] |
| **Salam** (`salam`) | Two grown Malays of the same sex, or of one family. | Both hands out, a light clasp without a grip, then the right hand is brought to the heart with a small nod. | living | [4] [5] |
| **Hand on the heart** (part of `hormat`) | A Malay man and a Malay woman who are not of one family; a Malay with anybody of another community. | No hand is taken. The right hand on the heart, a nod, a smile. | living | [4] [5] [6] |
| **Each in their own way** (`hormat`) | People of two communities; the younger greets first, the other answers a moment later in their own way. | Malay: hand on the heart. Chinese: fist in palm and a nod. Tamil: palms together (*vanakkam*). Kadazan and Iban: a raised hand and a nod (see "left out"). | living | [4] [7] [8] |
| **Zuoyi, and calling the elder first** (`yi`) | A Chinese child (or a younger one of the family) before an elder. | The child speaks first (calls the elder by their title), then the joined hands, fist in palm, rise to the brow and come down with a bow from the waist. The elder answers with a nod and fist in palm. | old (the bow with joined hands is the ordinary greeting of Ming times; the handshake came much later) | [7] [9] |
| **Tea with both hands** (`teh`) | A younger Chinese person to an elder of the house, near home. | The cup on its saucer is held out with both hands and a lowered head; the elder takes it with both hands and sips. | old | [7] [10] |
| **Touching the feet, and the blessing** (`kaki`) | A Tamil child, or grown child, with an elder of their own family. | Palms together first; then a step nearer and down, knees giving, the right hand to the elder's feet for a breath and from there to one's own brow; up, palms together, head bowed. The elder's right hand is raised and comes over the bowed head while the blessing is said. Seldom: it is for a morning, a leave-taking, a homecoming, not for every meeting. | old | [11] [12] |
| **Vanakkam** (in `hormat`, and the plain greeting) | Tamil villagers with everybody. | Palms together at the chest, the head bowed. | old | [11] |
| **Kolam at the door** (`kolam`) | A Tamil woman at her own door, at first light, once a day. | Drawn on the ground in rice flour (the game's existing drawing, now also on ordinary days). | old | [13] |
| **The betel box** (`sirih`) | The one at home and a grown caller at the door, of any community. | The box (*tepak sirih*) is held out with both hands and a lowered head; the guest takes a quid with the **right** hand and chews; the box stays with the host. | old: "everyday hospitality consisted in the sharing of betel, not food" (Reid); offered in Malay, Tamil, Peranakan and Iban houses alike | [14] [15] [16] [17] |
| **Rice wine at the ladder** (`tuak`) | A Kadazan or Iban host at their own door and a grown guest who drinks. Never a Malay on either side. | A cup cut from bamboo, held out with both hands; taken with both hands and sipped. | living (tuak, lihing and tapai are old; that a guest is met with a cup is described for longhouses today) | [17] [18] [19] |
| **Water for an elder** (`minum`) | A Kadazan or Iban child and an old person, near home. | A coconut shell of water brought and held out with both hands; taken with both hands. | kept simple (see below) | - |
| **A plate over the fence** (`juadah`) | Neighbours at the door of one of them, mostly of two communities. | A covered plate held out with both hands, taken with both hands and a nod of thanks. What is on it is chosen for the one who receives it (below). | living | [4] [6] |
| **Carrying an elder's load** (`beban`) | Anybody younger with any old person. | The elder's basket is handed over with both hands and carried for them; thanks. | living, and everybody's | - |
| **Tunduk, minta lalu** (`lalu`) | A Malay walking past an old person who stands or sits. | Walks by with the back bent a little, the right hand held low before them, eyes down; the elder nods. | living; kept simple | [20] |
| **Calling in, shoes off** (`naik`) | A grown caller at the door of another house, any community. | A greeting at the foot of the ladder, each in their own way; one sandal and the other slipped off and left side by side; the host's open right hand shows the way up. | living for all five (a house on posts is entered barefoot) | [4] [6] [17] |

### What may be offered to whom

The game already knew one rule: Muslims do not work where rice wine is made or poured (`D.may_work`, `D.COMM_INFO`
"tuak"). The same flag decides here who is a Muslim.

- **No pork and nothing fermented** is handed to a Malay, or by a Malay.
- **No beef** is handed to a Tamil villager, or by one.
- Rice wine is offered only where both the host and the guest drink.
- What is allowed is still given: pork dumplings between Chinese, Kadazan and Iban neighbours, beef rendang from a
  Malay kitchen to those who eat it. The safe dishes (kuih, fruit, sticky rice, vadai) go to everybody.
- The **left hand** gives nothing: everything is held out with both hands, or taken with the right.

## Where sources disagree, and what was chosen

- **Brow, nose or lips?** The hand is "kissed" with the nose and brow, not the lips or the cheek; some religious
  writers ask that it never look like a prostration [2] [3]. The game shows a bow of the head onto the hand held in
  both hands, never a kneel in everyday life (the kneeling form already in the game stays with the Raya morning).
  The game's figures have large heads and short arms: a hand held where the brow could reach it cannot be held at
  all, so the face is lowered until the nose is on the hand and the brow just over it.
- **One hand or two at the feet?** Both are described [11] [12]; the right hand alone, then brought to one's own
  brow, is the everyday form and the one the figures can do without the head going into the elder. Chosen.
- **Children and unrelated adults.** Rules on touch between the sexes apply to grown people; a child greets every
  elder. Grown people outside the family: only man to man and woman to woman; otherwise the hand on the heart.
- **Touching feet.** In most Tamil families it is for occasions and for one's own elders, and elders sometimes stop
  the child half way [11] [12]. So: family only, and less often than the other customs.
- **Tunduk lalu.** Everybody who grew up with it knows it; my searches found no good written description, only
  general writing on *adab* towards elders [20]. The mildest form is shown, and only by Malay villagers.
- **Kadazan and Iban greetings.** "Traditionally the Iban do not shake hands to welcome visitors" [17]; for an old
  everyday gesture of greeting or of a child towards an elder in either community I found no source I trust. None was
  invented. They greet with a nod and a raised hand as before, and their warmth is shown in what the sources do
  describe: the cup and the betel at the ladder, and in what is everybody's: water brought to an elder, a load carried.
- **Rice wine and betel in Sabah.** Tapai and lihing as hospitality are described mostly around Kaamatan [19]; betel
  (*moginggat*) as a social habit of older Dusun women [21]. Both are shown as an offer at the door, not as a ritual.

## Before the ruler

On one day of the year the Sultan walks through the kampung, and the player may walk as him (`court.gd`). Nobody
is made to bow by a rule of the game: it is a treat, and it is never part of a Cabaran run. What people do then:

| Who | What is shown | Motion |
|---|---|---|
| Malay | The **sembah**: palms together, raised until the thumbs are at the brow, the head lowered to them. A grown person within a step of him, and one in three of the others, bends a knee as well. | `ry_sembah`, `ry_sembah_k` |
| Chinese | A deep bow with the hands clasped before the chest (the everyday *gongshou*, deeper and held). | `ry_gong` |
| Indian | Palms together at the chest and the head bowed (the everyday *vanakkam*, held). | `ry_vanakkam` |
| Kadazan-Dusun, Iban | A bow with the right hand on the chest. | `ry_dada` |
| A child | Stares first, then copies the nearest grown-up who is bowing, in a hurry. | the grown-up's |
| An elder | The same bow as their people's, slower and not as deep. A walking stick is put by where the bow wants both hands; an old Kadazan-Dusun or Iban who has one bows leaning on it. | `ry_stick` |
| Warriors and guards | The weapon grounded, the head bowed; they do not leave their watch. | `ry_guard` |

- The sembah is kept for this one person: on this day, and where he passes on a feast day in the litter or on the
  royal elephant (`outing.gd`; the same bows, and the people step aside first). In the lane, otherwise, nobody makes it.
- White over the ruler and yellow over the family are the umbrellas of a feast day's outing; no villager carries either.
  The ruler, the family and those who serve them have no names, and nothing comical happens to them.
- The bows of the other four communities are the everyday greetings of this page made deeper and held longer. They are
  a choice of the game: no source was found for how each community of a 15th-century port greeted the ruler in the
  street, and none is claimed. Nothing here is a rite of any faith; nobody prostrates.
- Somebody carrying a load does not bow: they stop and turn to him. Nobody bows twice in a short while, and people
  further than a few steps go on with their day.
- **Yellow** is the ruler's colour and is worn by the Sultan alone; his umbrella is the only yellow one that day. He
  wears a tied headcloth (*tengkolok*), not a songkok and not a crown.
- What he is called: "Tuanku"; the Malay cheer is "Daulat Tuanku". The other lines are plain good wishes.

`--check=sultan` walks him past people of all five communities, a child, an elder and a guard, and measures who
bowed, in which manner, how near he was, and that each rose again. `--sultan=<scene>` sets a scene for a picture.

## Left out, and why

- **Kowtow** before parents and ancestors: belongs to New Year, weddings and the altar; too close to a rite for play.
- **Full prostration** (*sashtanga namaskaram*): for temples and great occasions.
- **Thamboolam / betel given to departing guests** at Tamil weddings: a ceremony; the everyday betel box covers it.
- **Miring**, the Iban offering at the head of the ladder, and the bobohizan's rites: worship, not manners.
- **Helping an elder up a step**: the houses' steps are not places two figures can stand on side by side; the load
  carried for an elder is shown instead.
- **Cheek kissing, handshakes, "salam" with a firm grip**: modern.
- **A wife kissing her husband's hand**: widespread today, but its age is unclear; husband and wife exchange the plain salam.

## How the motion is kept honest

Two people play on one clock and are told every step where the other's hand, head and feet are, so the hands meet at
every pair of heights (a child of 0.62 before an elder, a tall son before a small grandmother). `--check=customs`
poses every custom at every pair of ages and sexes and measures the gap between the hands; it also plays each in the
kampung, calls one of the two away in the middle, saves, and walks as a villager who greets.
`--customs=<id>` draws one as a film strip (`--who=melayu,f,0;melayu,m,2` chooses the two), `--stage=<id>:<seconds>`
plays it in the kampung under the camera for a picture.

## Sources

1. "Salim / cium tangan" in *Etiquette in Indonesia*, Wikipedia: https://en.wikipedia.org/wiki/Etiquette_in_Indonesia
2. NU Online, "Habib Syech: Cium Tangan dengan Hidung, Bukan dengan Pipi": https://nu.or.id/nasional/habib-syech-cium-tangan-dengan-hidung-bukan-dengan-pipi-uxQ0M
3. detikHikmah, "Bagaimana Hukumnya Mencium Tangan Guru dalam Islam?": https://www.detik.com/hikmah/khazanah/d-8287208/bagaimana-hukumnya-mencium-tangan-guru-dalam-islam
4. Cultural Atlas, "Malaysian Culture: Greetings" and "Etiquette": https://culturalatlas.sbs.com.au/malaysian-culture/malaysian-culture-greetings (read through search results only: the site could not be opened from where this was written)
5. Facts and Details, "Customs, manners and etiquette in Malaysia": https://factsanddetails.com/southeast-asia/Malaysia/sub5_4b/entry-3639.html
6. Rough Guides, "Customs and etiquette in Malaysia": https://www.roughguides.com/malaysia/culture-etiquette/
7. "Etiquette in Asia", Wikipedia: https://en.wikipedia.org/wiki/Etiquette_in_Asia ; SCMP, Chinese dining etiquette (elders first, both hands): https://www.scmp.com/lifestyle/chinese-culture/article/3319792/chinese-dining-etiquette-dos-and-donts-who-eats-first-chopstick-manners-and-more
8. "Greeting", Wikipedia: https://en.wikipedia.org/wiki/Greeting
9. 《从跪拜到作揖——中国古代拜礼的沿革》, 澎湃新闻: https://www.thepaper.cn/newsDetail_forward_26735360 ; 赵克生,《修书、刻图与观礼：明代地方社会的家礼传播》: https://www.aisixiang.com/data/97854.html
10. China Fetching, "Daily etiquette in traditional China": https://chinafetching.com/tradition-of-china-daily-etiquette
11. "Pranāma", Wikipedia: https://en.wikipedia.org/wiki/Pranam
12. USC Digital Folklore Archives, "Touching elders' feet": https://folklore.usc.edu/?p=35989 ; Dartmouth Folklore Archive: https://journeys.dartmouth.edu/folklorearchive/?p=8091
13. Vijaya Nagarajan, *Feeding a Thousand Souls: Women, Ritual, and Ecology in India: An Exploration of the Kolam* (OUP): https://academic.oup.com/book/6309 ; Sahapedia, "Significance of Kolam in Tamil Culture": https://www.sahapedia.org/significance-of-kolam-tamil-culture
14. Fiona Lim, "A Bite of History: Betel Chewing in Singapore", BiblioAsia (National Library Board), quoting Anthony Reid: https://biblioasia.nlb.gov.sg/vol-16/issue-3/oct-dec-2020/betel-chewing/
15. Islamic Arts Museum Malaysia, "Malay World Gallery: Tepak Sirih": https://iamm.org.my/education/learning-resources/malay-world-gallery-tepak-sirih
16. "Tepak sireh", Wikipedia: https://en.wikipedia.org/wiki/Tepak_sireh ; "The Use of Betel Leaf Among the Malaysian Indians", Journal of Indian Studies (UM): https://ejournal.um.edu.my/index.php/JIS/article/view/31542
17. Facts and Details, "Iban life, society, villages, food": https://factsanddetails.com/indonesia/Minorities_and_Regions/sub6_3f/entry-9803.html ; Sarawak Tourism, "The Iban Heartland": https://sarawaktourism.com/blog/our-people-iban ; The Borneo Post, "A surviving tradition": https://www.theborneopost.com/2015/07/26/a-surviving-tradition/
18. "Iban culture", Wikipedia: https://en.wikipedia.org/wiki/Iban_culture
19. KDCA, "Kaamatan and the rule of the adat": https://kdca.org.my/kaamatan-and-the-rule-of-the-adat-customary-laws-and-traditional-practices/ ; "Kadazan people", Wikipedia: https://en.wikipedia.org/wiki/Kadazan
20. General writing on adab towards elders only: https://www.liputan6.com/hot/read/6234241/adat-melayu ; https://thesun.my/opinion/reclaiming-our-adab-adat-and-halus/
21. New Straits Times, "Masidi Manjun partakes moginggat": https://www.nst.com.my/amp/news/politics/2018/05/364549/masidi-manjun-partakes-moginggat-while-campaign-trail

These were found by ordinary web search in December 2026 and read as search summaries; a reader who knows better is
asked to say so, and the table is the place to change.
