# Surface kinds: which for what

Everything in the world is built in code (`game/scripts/mb.gd`) and drawn by one shader body
(`game/shaders/diorama_inc.gdshaderinc`). The last argument but a few of every primitive, `mat`, says what the thing is
made of; the vertex colour is the colour of the stuff itself. No kind uses a picture file (only the crowns of the trees do, which are no kind: see below).

![The sample board](surfaces.jpg)

The board: `godot --path game -- --sheet=x:surfaces --shot=out.png` (`--t=0.75` for lamplight, `--sheet=x:surfaces:33+34`
for some kinds only, `--zoom=` and `--at=x,z` to go nearer). The check: `tools/check.sh surfaces`
(and `buildings`: no building may be mostly plain paint; `things`: nor any good, tool, decoration, festival thing or thing in the hand; `nature`: nor any animal, plant or rock).

## The table

| kind | id | for | not for |
|---|---|---|---|
| COL | 0 | paint, lacquer, eyes, gems, small things of no stuff in particular | anything that has a kind of its own below |
| THATCH | 1 | roofs of palm thatch, straw, sheaves, brooms | hats and baskets (WEAVE) |
| WOOD | 2 | boards, posts, trunks, handles | bamboo |
| WEAVE | 3 | split bamboo woven in strips: walls, baskets, trays, hats | cloth, fine mats (PANDAN) |
| CLOTH | 9 | batik, where the dress rules allow it | plain cloth |
| SONGKET | 15 | court and wedding cloth with gold thread | everyday clothes |
| PANDAN | 16 | fine mats | baskets |
| GOLD | 8 | gold, brass, silver, bright blades | iron tools |
| GLAZE | 17 | glazed ware, porcelain | water jars and cooking pots of plain clay |
| COTTON | 23 | plain handwoven cloth: tunics, trousers, headcloths, sashes, awnings, sails, bark cloth | shiny cloth |
| STRIPE | 24 | the same, striped along v: everyday jackets and sarongs | flags and signs (their stripes mean something) |
| CHECK | 25 | the same, checked: men's sarongs, headcloths, tablecloths | robes of office |
| SILK | 26 | plain silk: robes, scarves, parasols, lanterns, banners | work clothes |
| HAIR | 27 | hair, buns, beards, horse and buffalo tails, tassels | brows (a thin line stays COL), fur |
| FUR | 28 | short hair: buffalo, cat, deer, goat, dog, tiger, a pelt worn on the head | long hair |
| FEATHER | 29 | hens, egrets, doves, feather headdresses | bat and insect wings |
| SCALE | 30 | fish, the naga, a dragon's back | roofs (TILE, SHINGLE) |
| LEATHER | 31 | belts, sandals, sheaths, bridles; in a pale colour the skin of a drum | cloth belts (COTTON) |
| CLAY | 32 | unglazed pots, water jars, stoves, flower pots, moulds | glazed ware (GLAZE), bricks (BRICK) |
| BAMBOO | 33 | bamboo poles, pipes, fences, slatted floors and beds; rattan and cane rods | woven strips (WEAVE) |
| ROPE | 34 | rope, cords, rattan bindings, coils, wreaths of straw | a single thread (COL) |
| SACK | 35 | rice sacks, coir mats, coarse bags | clothes |
| NET | 36 | a heap or a bag of net, where what lies behind is dark | nets hanging against the sky: build cords |
| PEEL | 37 | fruit, gourds, chillies, eggplants, coconuts still green | leaves (LEAF) |
| IRON | 38 | hoes, anvils, pots of iron, nails, hinges, cannon | bright blades (GOLD) |
| EARTH | 40 | trodden earth, garden soil, sand, ash, heaps of grain and spice | the land itself (its own shader) |
| TURF | 41 | short grass, grazed or trodden; moss | leaves and long blades (LEAF) |
| DRESSED | 42 | stone worked with a chisel: gravestones, column bases, steps, stone lions, paving slabs | cobbles and rubble (STONE), rock (CRAG) |
| LIMEWASH | 43 | painted stucco, limewash, mouldings and copings, in any colour | whole walls down to the ground (PLASTER: it has the grime of the foot), painted boards (WOOD) |
| BARK | 50 | trunks, buttresses, boughs, roots; the sawn face of a trunk (the cap of a `lathe`): year rings | sawn timber (WOOD) |
| PALM | 51 | the stem of a coconut or an areca palm: a ring for every fallen leaf | other trees (BARK) |
| LEAFAGE | 52 | the crown of a tree, a bush or a hedge behind its loose leaves: pointed leaves lapped over each other | single leaves (LEAF) |
| HIDE | 53 | the bare, folded skin of an elephant: creases round the body and a net of fine cracks between them | anything with hair on it (FUR), tanned skin (LEATHER) |
| POLISH | 54 | timber oiled and waxed: posts, panels and carved fronts of the palace, the great hall and the houses of prayer (`Coat.polish` turns their WOOD into it) | sheds, jetties, farm houses, anything left to the weather (WOOD) |
| LACQUER | 55 | red and black lacquer over wood: litters, howdahs, shields, painted posts | glazed ware (GLAZE), wood painted once with lime or oil (WOOD) |
| SKIN | 19 | faces and hands: no grain on them | everything else |

STONE 4, TILE 5, FIRE 7, PADDY 10, PLASTER 11, BRICK 12, SHINGLE 13, CARVE 14, CRAG 20 are as they were. FIRE is embers, hot iron and the mouth of a stove; an open flame is laid with `b.flame(...)`
(scripts/flames.gd) and is no kind of stuff.
GLOW 6 covers window panes, paper lanterns and other lights. `Models._h_lantern` uses the same pivot for the
cord, shade, brass fittings and tassel. On those vertices, `UV.xy` holds the offset in x and z from the knot and
`UV2.y` holds `MB.LANTERN` plus the vertical offset. Keep this tag within one unit of `MB.LANTERN`.
The light's halo, the building and its selection outline share the motion in `shaders/wind_sway.gdshaderinc`.
On a batik awning (CLOTH 9 with `UV2.y = 4`), the wind lifts the span between the rails. The hem uses COTTON 23
with ordinary sway. Keep vertex alpha at 1 on fixed edges and match it across both sides of each seam.

LEAF (100, and 101 for the rice) goes to the double-sided surface and stays the last. The ids 21 and 22 are left free.
The small leaves, blades and petals of soft plants (`Green`, game/scripts/green.gd) are LEAF too, with UV2.y = 2: they are
lit as the round body they grow on, whichever side of them is seen, and their UV runs -1..1 across and 0..1 along the leaf.
Low plants are made with `Green.body`, `Green.cushion` and `Green.posy`, not with a few large leaves. The game itself never
measures them: whoever draws a plant otherwise leaves its plain form in `Bodies` as it is. The short grass of the
lawns has a shader of its own (`Turf`, shaders/turf.gdshader) that takes its colour from the ground's.
The crowns of the woods (`Crowns`, game/scripts/crowns.gd) are no kind of stuff. They are small cards that turn to whoever looks,
each with a bunch of leaves from one sheet (game/assets/leaves.png, drawn by tools/make_leaves.py), in a surface of their own
(`MB.crown`, shaders/crown_inc.gdshaderinc). On them UV is how far a corner lies from the middle of its card and UV2 the place on the
sheet less 2 along u, or less 3 when the card throws no shadow. A bunch should fill its square: empty corners are painted too.
New kinds go after 55; ids are never changed (39 and 44 to 49 are left free).

## The clear coat

GLAZE, LACQUER and POLISH have a thin clear layer over the pattern (`coat` in `diorama_inc.gdshaderinc`, 0 to 1). It lies smooth over the
grain, catches the sun and nearby lamps, and picks up more sky at grazing angles. Reflections use the horizon and
the colour of the air at the current hour. Saver keeps this broad reflection and skips the extra clear layer.

Rain darkens porous materials such as cloth, thatch, rope and unglazed clay. A film of water collects on tile, metal,
glaze and individual leaves, with less on rough stone and bare timber. New materials absorb rain by default.
Give a surface that holds water a positive `film` in the rain section of the shader. Check it with `tools/test_surfaces.gd`.

## The sky in the water

What mirrors shows the clouds (`sky_seen.gdshaderinc`): the sea, rivers, ponds, puddles, flooded paddies and, faintly, the clear coat. They are the clouds whose shadows cross the land: `Fx` moves both with one value (`sky_clouds`), and `DaySky` gives them the colour of the hour (`cloud_light`).

- `sky_over` says which part of the sky a level mirror shows at a spot of the picture. The view has no vanishing point, so every spot of flat water would show the same bit of sky; the clouds are therefore laid out over the picture, as a far thing is, and only a little of their way goes with the land. `tall` must keep its sign: it turns the picture the right way up.
- Whatever shows them takes them away where the mirror has found something (`bare` in `water.gdshader`): a house stands before the sky, however faintly the water shows it.
- Saver sets `sky_clouds.w` to 0 and `fine_detail` to 0. Ask both before reading a texture.
- The path of the low sun (`sun_streak` in `water_look.gdshaderinc`) is laid across the picture where the sun stands (`sun_path.w`, from `DaySky._lay_path`), and is gone when the view is turned so that the sun stands beside or behind it.
- `DaySky.golden` is 1 in the golden hour and 0 at noon, at night and in rain; `cloud_light.a` tells the shaders. Warm rims hang on it, not on the clock.

`--check=golden` looks at all of it.

## After the rain

Two values say how wet the world is. `wetness` is the film that stands on tile, glaze and stone in a shower; it is gone 40 seconds after it. `soaked` is what thatch, timber, woven walls, stone, soil and turf have drunk; it goes over two minutes and more, slower at night and under cloud. `damp.gdshaderinc` says how dark a spot still is: the open and sunny side is dry first, the ground under trees last. Kinds 1 to 4, 13, 14, 33, 40 and 41 darken by it. Cloth, skin, metal and sand do not. The land and the plots that wear out into it (`MB.soil`, UV2.y) ask the same `damp_soil`, so that no edge shows between them while they are wet.

## Which way it runs

`v` is up on a box and a cylinder and along a `tube`; `u` runs round it. On `Chars.Loft` (bodies) `v` runs along the body.

- HAIR and FUR lie along v. FEATHER and SCALE overlap toward lower v: on a body lofted from tail to head they lie right.
- STRIPE runs along v. CLAY has its rings round the axis of a `lathe` or `cyl`.
- BAMBOO on something round is one culm along v; on something flat it is split culms side by side, running along u.
- BARK runs along v, PALM has its rings across it (12 to a unit; give each piece of a stem a whole number of them).
- LEAFAGE spreads from the top down (`Coat.flat`), its leaves 9 across and 7 along to a unit.
- HIDE has its folds across v: on a leg, a trunk or a body lofted from end to end they go round it.
- ROPE is the same both ways.
- A ball (`sph`) has its poles above and below. On an animal the coat runs from the nose to the tail:
  `Coat.lay(b, from)` after the ball puts it so, and `Coat.flat(b, from)` lays a pattern on top of a rough lump.

When it runs wrong: `var from := b.mark()`, the primitives, then `b.pattern(from, 1.0, true)` (turned) or
`b.pattern(from, 1.0, false, true)` (pointing back).

## The ground of a plot, and how things grow old

The ground a building brings with it (EARTH or TURF, lying flat on the land, both ways longer than `MB.PLOT`) never ends in a
straight line. `b.quad`, `b.box`, `b.cyl` and `Models._w_poly` hand such a piece to `MB.soil`: its edge wanders in bays and tongues, all
inside the outline that was asked for, and runs out to the land without a step. There `UV2.y` counts how far the piece has gone over into the land, 0 to 1:
EARTH takes the colour of the trodden earth of `ground.gdshader`, TURF that of this place's grass (`lawn`, set by `Look`), with its seasons.
Nothing needs to be said for it. Paving with a kerb (STONE, DRESSED) keeps its line; a little earth and grass creeps over its rim.
What stands higher than a hand over the land is a floor or a bed and keeps its edge; fields of rice too, their dikes have to meet.
`tools/check.sh surfaces` measures every plot: no straight piece of edge longer than 0.4 tiles.

The paths people wear (`game/scripts/trails.gd`) and the wear round the houses lie in the map the ground reads anyway (`land_map`, R).

THATCH, SHINGLE and WOOD of a building look as old as they are. `Look` writes it into the unused fourth channel of `path_map` (1 new), from the
day the roof was laid (`Game.Bld.laid`: built, raised a level, mended). New leaf is golden; older leaf is greyer, has lengths from another
year in it and moss on the side away from the sun; posts darken near the ground. What is not a building (people, carts, pictures in
the build menu) has no age. The eave of a THATCH roof ends in straw ends of different length: `b.fringe`, which `b.roof` and the lofts call.

## How large it is

Patterns are drawn in units of the world (a tile is 1): about 118 threads of COTTON to a unit, 100 pebbles of LEATHER,
62 hairs of FUR side by side, 22 feathers, 40 hammer marks, 5 nodes of a round BAMBOO, 30 strands of ROPE, 24 cracks of HIDE. That suits a house, an awning, a jar.
People are drawn at 1.6 times that (`Loft.us`). `MB.grain` does the same for the lathes, tubes, tori and
cylinders of one builder (kinds from COTTON on); figures set it to 1.6. For something small in the hand make it finer: `b.pattern(from, 2.0)`.
As a rule a thing should show six to twenty repeats across, no more: finer than that is lost on a phone, coarser looks
like a toy.

Every kind fades with `seen()` before its repeats come down to two pixels, and keeps its brightness, so that nothing
flickers from afar. Do not add a pattern without it. The Saver setting (`fine_detail` 0) keeps the structure and drops the
second and third noise.

Stripes and checks take their second and third colour from the cloth's own: bleached and dyed twice. A dark cloth gives
quiet checks, a middle one clear checks.
