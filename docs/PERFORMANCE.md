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
