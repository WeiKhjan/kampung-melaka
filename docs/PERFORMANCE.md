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
- **The clear coat** is one more branch, with no texture read. `test_surfaces.gd --against` with the older shader in the town: +1.4 %, +1.6 % and -2.1 % at zoom 3, 8 and 16.
- **After rain** the ground works out one reflection more; no texture read.
- **Lamps in damp air** use the cards that were there, up to 1.8 times as wide in heavy rain. In dry air they are a tenth wider.

No phone was measured.

## Ground updates

Footsteps and tree cover now reuse the building data. Only changes to the road layout or level trigger a new road texture. Unchanged land pixels skip the cubic resize and texture upload.

Median time in milliseconds for an update, over 32 calls per case in a 64 × 64 test settlement with 120 road entries and 65 other buildings. The same seeded heat and canopy changes were applied to each build. The resulting road and land texture checksums matched in every case.

| Update | Before | After |
|---|---:|---:|
| Footsteps | 26.7 | 9.4 |
| Road upgrade | 28.1 | 12.5 |
| Canopy | 32.5 | 8.8 |
| Unchanged land | 28.6 | 2.0 |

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
