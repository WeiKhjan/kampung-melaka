class_name Terrain
extends Node3D
## The diorama itself: an N x N tile block of land and water, one of five real places the player can settle.
## SITES describes each place; `use_site()` selects one and everything here (shape, plants, landmark) follows it.
##
## To change the size of the land: N here (it must stay a multiple of CHUNK). The places in SITES and every position
## in this file are written for a land of 48 tiles and grow with it (K); camera, ground maps, mist, rain and shaders
## are derived from N.

const N := 64
const K := N / 48.0       # how much larger the land is than the one the places were drawn for
const GRASS := 0
const SAND := 1
const WATER := 2
const JUNGLE := 3
const ROCK := 4
const CLEARED := 5     # jungle whose trees have been felled: walkable, only roads may be laid on it
const ORE := 6         # tin deposit: kept for the mine
const CAVE := 7        # the floor of a cave: walked on, never built on
const GORGE := 8       # a deep valley between mountains (Gorge): neither water nor rock, and only a bridge leads over it
const SEA_Z := N - 6.0 * K     # open sea south of this line
const WATER_Y := -0.07
const LAND := SEA_Z - 6.0 * K    # length of the open country from north to south: scales what grows along the rivers
const DEEP := 2.7          # tiles inside the forest from which the trees are thinned out
const RES := 3          # ground vertices per tile
const CHUNK := 8        # tiles per ground chunk (keeps the per-mesh light count low)
const SLAB_Y := -3.4      # underside of the cut slab
const BOAT_Y := WATER_Y + 0.035   # the boards of a boat one stands in

## The places. Rules they all keep: open water south of SEA_Z (harbour, ships, pirates), 900+ buildable tiles in one
## broad meadow, jungle for game, start tiles for the palace and first house, bridges where a river would split the land.
## mark: [x, z, scale] frame of the landmark (falls, mountain, limestone): those are authored in their own coordinates
## river: x = c0 + c1 sin((z - c2) c3) + c4 sin(c5 z), from z0 down to the south shore; half width, extra width at the mouth
## pools: ponds [x, z, radius]; on sites 0 and 1 the first one lies under the falls
## copses: groves standing in the open country [x, z, half width, half depth]; glades: clearings in the forest, same form
## knolls: rock outcrops [x, z, radius, height]
## bridges: [row, from x, to x]   view: opening camera [offset x, offset z, zoom]
## was: palace tile on the old 32-tile land (see from_small)
## mods: output bonus per building ("trade" = harbour deals)   tiger: chance of one on an ordinary night
## ore: top-left tiles of the 2x2 tin deposits at the forest margin
## layers: what grows at the forest's edge, middle and heart, as [cumulative chance, kind]; low: undergrowth
## streams: more rivers than one, each a line of [x, z, half width] points that is rounded into bends (see _lay_streams)
## boats: true where the land lies in pieces between the rivers and there are no bridges: people cross from one boat
##   landing to another, and nothing is built on a bank no boat reaches (Game.Lanes)
## flood: how far the high water comes, as a share of Hazard.REACH (a land of rivers would otherwise go under whole)
## shores: an island: where the land ends in the west and east, and (a third number) in the north as well
## waves: how much surf breaks on its sea shore and runs up the sand (0: none, the water is a great river or a lake;
##   1: an open coast). The rivers, ponds and lakes of a place lie calm whatever it says (shaders/shore.gdshaderinc)
## beach: how broad the sand is (tiles); green: on an island that is all sand, the one patch of grass [x, z, radius]   mist: how much of it hangs over the place at every hour (0..1)
const SITES := [
	{
		"id": "melaka", "waves": 0.45, "ore": [[15, 7], [28, 7], [37, 7], [44, 20], [4, 22]], "istana": [20, 13], "was": [15, 8], "rumah": [25, 14], "view": [1.4, 1.6, 11.5], "mods": {}, "tiger": 0.6,
		"mark": [2.0, 2.0, 1.25],
		"river": [11.3, 1.9, 10.0, 0.24, 0.35, 0.9], "z0": 9.75, "half": 1.15, "mouth": 1.1, "pools": [[10.9, 10.4, 1.8], [34.0, 28.5, 1.7]],
		"copses": [[48.0, 13.0, 5.4, 9.0], [36.0, 20.0, 1.7, 1.5], [22.5, 31.5, 1.7, 1.9], [41.0, 31.5, 2.0, 1.6], [47.5, 36.5, 2.4, 2.6]], "glades": [[4.6, 31.8, 4.8, 5.4]],
		"bridges": [[17, 8, 18], [31, 5, 15]],
		"grass": ["638a4a", "7c9f56", "a0a45c"], "floor": ["4a6b30", "6b8038"], "sand": ["ecd6a4", "dcc188"], "bank": "9b7f55", "bed": ["c9b482", "7c8f6c"],
		"layers": [[[0.16, "rain2"], [0.34, "banana"], [0.42, "bamboo"], [0.5, "palm"]],
			[[0.34, "rain2"], [0.54, "rain"], [0.62, "bamboo"], [0.7, "palm"], [0.78, "banana"]],
			[[0.36, "rain"], [0.62, "tall"], [0.7, "rain2"], [0.77, "palm"]]],
		"low": [[0.42, "fern"], [0.6, "bush"], [0.72, "pandan"], [0.82, "rock"]],
		"crag": ["rain2", "rain", "tall", "bamboo"],
	},
	{
		"id": "kinabalu", "ore": [[18, 7], [28, 7], [43, 13], [42, 26], [5, 26]], "istana": [21, 13], "was": [15, 10], "rumah": [26, 14], "view": [0.0, 0.5, 14.5], "mods": {"balak": 0.2, "pemburu": 0.2, "sawah": -0.15, "jeti": -0.15}, "tiger": 0.6,
		"mark": [3.0, 0.0, 1.25],
		"river": [11.2, 2.6, -0.9, 0.15, 0.3, 1.3], "z0": 9.25, "half": 1.2, "mouth": 1.2, "pools": [[13.9, 9.6, 1.7]],
		"copses": [[48.5, 19.0, 6.0, 11.0], [32.0, 30.5, 2.0, 1.6], [22.0, 32.0, 1.8, 1.8], [46.0, 36.0, 3.6, 3.0]], "glades": [[3.6, 33.6, 5.2, 5.0]],
		"knolls": [[36.5, 21.0, 1.9, 0.9], [39.0, 33.0, 1.7, 0.75]],
		"bridges": [[17, 8, 18], [33, 4, 14]],
		"grass": ["557c4a", "6c9458", "8f9c62"], "floor": ["3d5c30", "5a7238"], "sand": ["b3aa98", "9a917f"], "bank": "857a68", "bed": ["a8a594", "6d8078"],
		"layers": [[[0.14, "rain2"], [0.26, "canopy"], [0.36, "banana"], [0.5, "bamboo"]],
			[[0.2, "rain2"], [0.5, "canopy"], [0.62, "tall"], [0.72, "bamboo"]],
			[[0.4, "canopy"], [0.62, "tall"], [0.76, "rain2"]]],
		"low": [[0.4, "fern"], [0.52, "bush"], [0.66, "pitcher"], [0.8, "rock"]],
		"crag": ["canopy", "tall", "canopy", "rain2"], "palms": 0.04,
		"waves": 0.6, "shallow": Color(0.62, 0.86, 0.82), "middle": Color(0.2, 0.56, 0.6), "deep": Color(0.07, 0.3, 0.4), "surf": 0.55, "rapid": 0.7, "strata": Color(0.92, 0.98, 1.12),
	},
	{
		"id": "langkawi", "ore": [[12, 6], [21, 6], [30, 6], [38, 7]], "istana": [19, 11], "was": [15, 9], "rumah": [24, 12], "view": [0.3, 0.6, 12.5], "mods": {"jeti": 0.2, "trade": 0.15, "balak": -0.15}, "tiger": 0.45,
		"mark": [0.0, 0.0, 1.25],
		"shores": [7.6, 44.6], "pools": [[45.6, 9.6, 3.2], [30.0, 31.0, 1.8]],
		"copses": [[34.0, 18.5, 2.1, 1.7], [19.0, 30.0, 1.9, 1.9], [38.0, 33.5, 2.3, 1.7], [13.0, 22.5, 1.5, 2.0]],
		"knolls": [[39.2, 25.0, 1.7, 0.8]],
		"bridges": [],
		"grass": ["6d9450", "88a85a", "b0ad66"], "floor": ["557a34", "768a3c"], "sand": ["f6ead0", "eadbb6"], "bank": "cdb88a", "bed": ["efe0b4", "b9d0a8"],
		"layers": [[[0.2, "palm"], [0.34, "banana"], [0.46, "rain2"]],
			[[0.3, "canopy"], [0.48, "rain2"], [0.66, "palm"], [0.74, "bamboo"]],
			[[0.45, "canopy"], [0.65, "rain"], [0.78, "palm"]]],
		"low": [[0.34, "fern"], [0.54, "bush"], [0.74, "pandan"], [0.82, "rock"]],
		"crag": ["canopy", "rain2", "canopy", "palm"], "palms": 0.15,
		"waves": 1.0, "shallow": Color(0.62, 0.96, 0.84), "middle": Color(0.12, 0.76, 0.76), "deep": Color(0.02, 0.45, 0.62), "strata": Color(1.18, 1.14, 1.05),
	},
	{
		"id": "negara", "ore": [[32, 5], [40, 5], [42, 21], [15, 17], [3, 25]], "istana": [25, 14], "was": [18, 11], "rumah": [30, 15], "view": [-0.5, 1.0, 13.5], "mods": {"sawah": 0.15, "pemburu": 0.2, "jeti": -0.1}, "tiger": 0.9,
		"river": [10.0, 1.4, 12.0, 0.22, 0.35, 0.8], "z0": -9.0, "half": 2.2, "mouth": 1.4, "brook": [12.6, 17.0, 22.5, 1.25], "pools": [[37.0, 23.5, 1.5]],
		"copses": [[48.5, 15.0, 6.5, 11.5], [31.5, 30.0, 2.2, 1.8], [22.5, 33.0, 1.9, 2.3], [39.5, 33.0, 2.4, 1.9], [48.0, 37.0, 3.0, 3.6]], "glades": [[2.8, 32.0, 4.2, 4.4]],
		"bridges": [[14, 16, 24], [32, 3, 16]],
		"grass": ["4a7436", "608a40", "8b9048"], "floor": ["3c5a28", "5c7030"], "sand": ["cdb387", "b2976a"], "bank": "866a44", "bed": ["a8935c", "5f6b40"],
		"layers": [[[0.18, "rain2"], [0.3, "banana"], [0.4, "bamboo"], [0.5, "canopy"]],
			[[0.4, "canopy"], [0.54, "rain"], [0.66, "rain2"], [0.74, "tall"]],
			[[0.36, "canopy"], [0.6, "tall"], [0.72, "rain"]]],
		"low": [[0.5, "fern"], [0.64, "bush"], [0.76, "pandan"], [0.82, "rock"]],
		"crag": ["canopy", "tall"], "palms": 0.03,
		"waves": 0.0, "shallow": Color(0.6, 0.7, 0.42), "middle": Color(0.28, 0.46, 0.27), "deep": Color(0.1, 0.27, 0.2), "surf": 0.12, "rapid": -0.5, "strata": Color(0.9, 0.86, 0.84),
	},
	{
		"id": "rajang", "ore": [[25, 6], [34, 6], [41, 13], [42, 23], [2, 22]], "istana": [21, 12], "was": [15, 11], "rumah": [26, 13], "view": [-0.8, -0.4, 14.0], "mods": {"balak": 0.2, "jeti": 0.15, "pemburu": 0.1, "sawah": -0.15}, "tiger": 0.6,
		"mark": [2.5, 0.0, 1.25],
		"river": [8.6, 2.3, 12.5, 0.2, 0.4, 0.7], "z0": -9.0, "half": 3.4, "mouth": 1.8, "pools": [],
		"bars": [[8.5, 13.4, 1.0, 2.3], [9.5, 25.6, 0.8, 2.0]],   # sandbanks in the stream: x, z, half width, half length
		"copses": [[16.6, 8.0, 3.1, 3.6], [32.5, 29.5, 2.2, 1.8], [22.5, 32.5, 1.9, 1.7], [48.0, 37.0, 2.6, 3.2]], "glades": [[1.4, 32.0, 3.6, 5.0]],
		"knolls": [[39.0, 31.0, 1.8, 0.8]],
		"bridges": [[18, 4, 17], [32, 1, 14]],
		"grass": ["4f7a3e", "658f4a", "8c9650"], "floor": ["35542a", "526a30"], "sand": ["d9bd88", "bfa06a"], "bank": "8f6a40", "bed": ["b8995e", "6f6a42"],
		"layers": [[[0.2, "canopy"], [0.34, "rain2"], [0.44, "banana"], [0.52, "bamboo"]],
			[[0.4, "canopy"], [0.54, "rain"], [0.68, "tall"], [0.74, "palm"]],
			[[0.4, "canopy"], [0.68, "tall"], [0.76, "rain"]]],
		"low": [[0.5, "fern"], [0.62, "bush"], [0.74, "pandan"], [0.82, "rock"]],
		"crag": ["canopy", "tall", "canopy"], "palms": 0.04,
		"waves": 0.0, "shallow": Color(0.72, 0.62, 0.38), "middle": Color(0.4, 0.4, 0.22), "deep": Color(0.17, 0.25, 0.16), "surf": 0.12, "rapid": -0.3, "strata": Color(1.0, 0.9, 0.8),
	},
	{
		# Gua Niah, Sarawak: a wall of limestone with the Great Cave in it; a clear river comes out from under the rock
		"id": "niah", "ore": [[15, 8], [34, 8], [41, 9], [3, 17], [2, 29]], "istana": [24, 15], "was": [24, 15], "rumah": [29, 16], "view": [-0.6, -2.6, 15.5], "mods": {"lombong": 0.2, "kebun": 0.15, "sawah": -0.1, "jeti": -0.1}, "tiger": 0.6,
		"mark": [0.0, 0.0, 1.0],
		"river": [10.6, 1.6, 10.0, 0.22, 0.3, 0.9], "z0": 6.2, "half": 1.0, "mouth": 1.1, "pools": [[10.3, 8.7, 1.55], [38.5, 15.0, 1.7]],
		"copses": [[48.5, 19.0, 5.0, 8.0], [29.5, 31.5, 2.0, 1.7], [39.0, 33.0, 2.2, 1.7], [47.5, 37.0, 2.4, 2.6], [17.5, 28.5, 1.6, 1.7]], "glades": [[25.0, 9.7, 6.2, 2.8], [3.2, 32.5, 3.6, 5.0]],
		"knolls": [[17.0, 19.5, 1.6, 0.9], [34.0, 25.0, 1.8, 0.9], [23.0, 36.0, 1.5, 0.8]],
		"bridges": [[18, 4, 17], [32, 4, 17]],
		"grass": ["5f8a48", "78a054", "9da860"], "floor": ["41622f", "607a38"], "sand": ["e6d7b0", "d2c194"], "bank": "a08a62", "bed": ["cfc7a4", "7d9480"],
		"layers": [[[0.16, "rain2"], [0.3, "banana"], [0.42, "bamboo"], [0.5, "canopy"]],
			[[0.36, "canopy"], [0.52, "rain"], [0.64, "rain2"], [0.74, "tall"]],
			[[0.4, "canopy"], [0.64, "tall"], [0.76, "rain"]]],
		"low": [[0.46, "fern"], [0.6, "bush"], [0.72, "pandan"], [0.84, "rock"]],
		"crag": ["canopy", "rain2", "canopy", "bamboo"], "palms": 0.05,
		"waves": 0.9, "shallow": Color(0.62, 0.9, 0.76), "middle": Color(0.2, 0.6, 0.52), "deep": Color(0.05, 0.32, 0.32), "surf": 0.2, "rapid": 0.2, "strata": Color(1.12, 1.1, 1.02),
	},
	{
		# Sungai Kinabatangan, Sabah: the river parts into arms and creeks on its way to the sea, and the land lies in
		# pieces between them. No bridges: boats.
		"id": "kinabatangan", "boats": true, "flood": 0.5, "ore": [[3, 15], [4, 33], [43, 13], [44, 35]], "istana": [22, 17], "was": [22, 17], "rumah": [27, 19], "view": [0.6, 1.4, 17.0], "mods": {"jeti": 0.25, "sawah": 0.1, "balak": -0.1}, "tiger": 0.35,
		"mark": [0.0, 0.0, 1.0],
		"streams": [
			[[22.0, -2.0, 2.0], [22.6, 4.0, 2.0], [23.6, 9.0, 1.9]],
			[[23.6, 9.0, 1.6], [18.4, 12.6, 1.5], [15.2, 18.6, 1.5], [14.6, 25.6, 1.5], [15.8, 32.0, 1.6], [14.8, 38.0, 1.8], [13.6, 46.0, 2.4]],
			[[23.6, 9.0, 1.6], [29.4, 12.0, 1.5], [32.8, 17.6, 1.5], [33.8, 24.6, 1.5], [32.4, 31.0, 1.6], [33.6, 37.6, 1.8], [35.0, 46.0, 2.4]],
			[[15.0, 29.4, 1.1], [19.6, 31.0, 1.05], [24.6, 30.0, 1.05], [29.4, 31.4, 1.05], [32.6, 30.4, 1.1]],
			[[14.8, 22.6, 0.95], [9.6, 20.8, 0.9], [4.6, 22.2, 0.9], [-2.0, 21.0, 0.95]],
			[[33.6, 22.0, 0.95], [38.6, 20.2, 0.9], [43.6, 21.8, 0.9], [50.0, 20.6, 0.95]],
		],
		"pools": [[41.6, 28.6, 1.7]],
		"copses": [[24.5, 35.5, 2.0, 1.6], [8.0, 29.0, 1.7, 2.0], [40.5, 14.0, 1.5, 1.6], [28.6, 25.4, 1.3, 1.2], [40.0, 36.5, 1.6, 1.5], [8.5, 14.0, 1.5, 1.4]], "glades": [],
		"bridges": [],
		"grass": ["52803f", "6c964c", "93a054"], "floor": ["38582b", "566e32"], "sand": ["d8c08e", "bea470"], "bank": "8a6c44", "bed": ["b39a62", "6c6a44"],
		"layers": [[[0.18, "banana"], [0.32, "rain2"], [0.44, "bamboo"], [0.54, "canopy"]],
			[[0.4, "canopy"], [0.54, "rain"], [0.66, "tall"], [0.74, "palm"]],
			[[0.4, "canopy"], [0.66, "tall"], [0.76, "rain"]]],
		"low": [[0.46, "fern"], [0.6, "bush"], [0.74, "pandan"], [0.8, "rock"]],
		"crag": ["canopy", "tall"], "palms": 0.06,
		"waves": 0.2, "shallow": Color(0.74, 0.66, 0.42), "middle": Color(0.44, 0.42, 0.25), "deep": Color(0.19, 0.26, 0.17), "surf": 0.1, "rapid": -0.4, "strata": Color(1.0, 0.92, 0.8),
	},
	{
		# Cameron Highlands, Pahang: a cool valley among hills cut into steps for the tea, in mist at every hour.
		# The water in the south is the highland lake.
		"id": "cameron", "mist": 0.62, "ore": [[40, 13], [40, 24], [40, 34], [12, 26]], "istana": [20, 16], "was": [20, 16], "rumah": [25, 17], "view": [-0.4, -1.6, 15.5], "mods": {"kebun": 0.25, "sawah": -0.2, "jeti": -0.1}, "tiger": 0.3,
		"mark": [0.0, 0.0, 1.0],
		"river": [33.0, 1.5, 6.0, 0.24, 0.35, 0.8], "z0": -1.0, "half": 0.7, "mouth": 0.8, "pools": [[18.0, 31.0, 1.5]],
		"copses": [[13.5, 22.0, 1.8, 1.6], [25.0, 34.0, 2.2, 1.6], [17.0, 12.0, 1.5, 1.3], [28.0, 24.5, 1.5, 1.5], [38.0, 36.5, 1.8, 1.5]], "glades": [],
		"knolls": [[24.5, 28.0, 1.4, 0.8]],
		"bridges": [[17, 29, 38], [29, 29, 38]],
		"grass": ["5a8c54", "74a263", "98b06c"], "floor": ["3a6136", "52783f"], "sand": ["d6cdae", "bfb690"], "bank": "8c7a5a", "bed": ["b9b79a", "6f8a80"],
		"layers": [[[0.18, "bamboo"], [0.34, "rain2"], [0.48, "canopy"]],
			[[0.4, "canopy"], [0.56, "tall"], [0.7, "rain2"], [0.78, "bamboo"]],
			[[0.45, "canopy"], [0.7, "tall"], [0.8, "rain"]]],
		"low": [[0.48, "fern"], [0.6, "pitcher"], [0.72, "bush"], [0.84, "flower"]],
		"crag": ["canopy", "rain2", "canopy"], "palms": 0.0,
		"waves": 0.0, "shallow": Color(0.62, 0.74, 0.7), "middle": Color(0.34, 0.5, 0.52), "deep": Color(0.16, 0.3, 0.36), "surf": 0.1, "rapid": 0.6, "strata": Color(0.94, 0.98, 1.08),
	},
	{
		# Pulau Redang, Terengganu: a small island with the sea on all four sides, white sand nearly all through (a
		# little green round its one pond) and coconut palms for a forest. shores: west, east and north edges of the land.
		"id": "redang", "ore": [[13, 12], [24, 12], [34, 12]], "istana": [21, 18], "was": [21, 18], "rumah": [26, 19], "view": [0.0, 1.2, 17.0], "mods": {"jeti": 0.3, "trade": 0.1, "sawah": -0.2, "balak": -0.1}, "tiger": 0.0,
		"mark": [0.0, 0.0, 1.0],
		"shores": [6.0, 42.0, 5.6], "beach": 99.0, "green": [24.6, 25.0, 4.2], "pools": [[24.6, 25.0, 1.6]],
		"copses": [[13.5, 30.0, 1.8, 1.6], [35.5, 21.5, 1.6, 1.8], [22.0, 35.5, 1.6, 1.3], [35.0, 33.0, 1.4, 1.4]], "glades": [],
		"knolls": [[37.6, 13.4, 1.7, 1.0], [11.4, 36.2, 1.4, 0.8]],
		"bridges": [],
		"grass": ["74a052", "8eb25c", "b6b56a"], "floor": ["6f9448", "9aa35a"], "sand": ["fbf4e2", "f2e6c8"], "bank": "d9c79c", "bed": ["f4e8c4", "bfdcc0"],
		"layers": [[[0.5, "palm"], [0.62, "banana"]],
			[[0.66, "palm"], [0.74, "banana"], [0.79, "rain2"]],
			[[0.72, "palm"], [0.8, "canopy"]]],
		"low": [[0.3, "pandan"], [0.5, "fern"], [0.62, "bush"], [0.72, "shells"]],
		"crag": ["palm", "palm", "rain2"], "palms": 0.3,
		"waves": 1.0, "shallow": Color(0.66, 0.98, 0.9), "middle": Color(0.1, 0.8, 0.84), "deep": Color(0.02, 0.42, 0.7), "strata": Color(1.2, 1.16, 1.06),
	},
	{
		# Tasik Chini, Pahang: a lake of lotus in the middle of the land, with one river out of it to the sea.
		# The first three pools run together into the lake.
		"id": "chini", "ore": [[9, 12], [9, 26], [22, 9], [40, 10], [43, 33]], "istana": [14, 16], "was": [14, 16], "rumah": [19, 17], "view": [1.6, 0.6, 16.5], "mods": {"jeti": 0.25, "balak": 0.1, "trade": -0.1}, "tiger": 0.55,
		"mark": [0.0, 0.0, 1.0],
		"river": [31.6, 1.3, 27.0, 0.3, 0.3, 0.9], "z0": 24.0, "half": 0.85, "mouth": 1.2,
		"pools": [[31.0, 19.6, 6.4], [37.0, 25.8, 4.6], [25.2, 25.0, 3.9], [12.0, 32.5, 1.5]],
		"copses": [[18.0, 26.0, 1.7, 1.6], [10.0, 37.0, 1.9, 1.6], [41.0, 36.0, 2.0, 1.7], [42.0, 16.0, 1.6, 1.8], [22.0, 36.0, 1.5, 1.4]], "glades": [],
		"knolls": [[19.6, 12.4, 1.4, 0.8]],
		"bridges": [[33, 27, 37], [38, 27, 38]],
		"grass": ["548546", "709c52", "98a65a"], "floor": ["3a5c2e", "587234"], "sand": ["dcc99a", "c4ae7c"], "bank": "8e7850", "bed": ["a7a06a", "5d7458"],
		"layers": [[[0.18, "rain2"], [0.3, "banana"], [0.42, "bamboo"], [0.52, "canopy"]],
			[[0.38, "canopy"], [0.54, "rain"], [0.66, "tall"], [0.74, "rain2"]],
			[[0.4, "canopy"], [0.66, "tall"], [0.78, "rain"]]],
		"low": [[0.44, "fern"], [0.6, "bush"], [0.76, "pandan"], [0.82, "rock"]],
		"crag": ["canopy", "tall", "rain2"], "palms": 0.06,
		"waves": 0.0, "shallow": Color(0.66, 0.76, 0.5), "middle": Color(0.3, 0.52, 0.4), "deep": Color(0.1, 0.32, 0.3), "surf": 0.12, "rapid": -0.4, "strata": Color(1.02, 0.96, 0.86),
	},
	{
		# Lembah Bujang, Kedah: an open rice plain under Gunung Jerai, with the brick and stone of temples a thousand
		# years older than Melaka. Hardly any forest: a belt under the mountain and another at the far edge.
		# ruins: the tiles each temple stands on [i, j, w, d]
		"id": "bujang", "ruins": [[14, 13, 4, 4], [23, 7, 3, 3], [8, 29, 3, 3]], "ore": [[19, 6], [35, 6], [12, 20], [42, 14], [42, 28]], "istana": [22, 17], "was": [22, 17], "rumah": [27, 18], "view": [-0.6, -1.0, 16.5], "mods": {"sawah": 0.25, "trade": 0.15, "balak": -0.2}, "tiger": 0.35,
		"mark": [0.0, 0.0, 1.0],
		"river": [31.0, 1.6, 8.0, 0.2, 0.4, 0.7], "z0": -1.0, "half": 1.1, "mouth": 1.6, "pools": [[20.0, 31.0, 1.6], [10.0, 23.0, 1.3]],
		"copses": [[38.0, 24.0, 1.5, 1.4], [15.0, 36.0, 1.8, 1.4], [24.0, 37.0, 1.4, 1.3]], "glades": [],
		"bridges": [[15, 25, 38], [29, 25, 38]],
		"grass": ["7e9c4a", "9cb056", "c6ba62"], "floor": ["4a6c30", "6c8038"], "sand": ["e4d2a2", "ccb880"], "bank": "9a7c4e", "bed": ["b9a468", "76724a"],
		"layers": [[[0.2, "banana"], [0.34, "rain2"], [0.46, "palm"], [0.54, "bamboo"]],
			[[0.36, "canopy"], [0.54, "rain"], [0.66, "rain2"], [0.74, "palm"]],
			[[0.42, "canopy"], [0.64, "tall"], [0.78, "rain"]]],
		"low": [[0.4, "fern"], [0.58, "bush"], [0.72, "flower"], [0.82, "rock"]],
		"crag": ["canopy", "rain2", "tall"], "palms": 0.12,
		"waves": 0.35, "shallow": Color(0.72, 0.7, 0.46), "middle": Color(0.4, 0.46, 0.3), "deep": Color(0.15, 0.28, 0.22), "surf": 0.3, "rapid": -0.4, "strata": Color(1.04, 0.94, 0.82),
	},
	{
		# Banjaran Bengoh, Padawan, Sarawak: old Bidayuh country. Several mountains high above the clouds, the valleys
		# between them sunk deep below the building land (see Gorge), and bamboo bridges from one to the next. The
		# palace's mountain is joined by a saddle to a broad one in the south with a lake on it; that is the water there.
		# peaks: the higher tops that nobody builds on [x, z, radius, height]
		"id": "bengoh", "slab": -9.6, "ore": [[17, 13], [31, 22], [15, 36], [42, 12], [5, 14]], "istana": [26, 15], "was": [26, 15], "rumah": [21, 17], "view": [2.6, 0.4, 16.0], "mods": {"kebun": 0.2, "balak": 0.15, "sawah": -0.1, "trade": -0.15}, "tiger": 0.3,
		"mark": [0.0, 0.0, 1.0],
		"gorges": [
			[[10.4, -3.0, 2.1, 6.6], [10.0, 4.0, 2.1, 6.6], [11.0, 9.0, 2.3, 6.8], [10.4, 15.0, 2.0, 6.6], [11.2, 21.0, 2.1, 6.6], [9.6, 25.6, 2.2, 6.6], [4.6, 28.0, 2.0, 6.8], [-3.0, 28.4, 2.1, 7.0]],
			[[11.0, 9.0, 2.0, 6.8], [17.0, 8.4, 2.0, 6.6], [23.0, 9.5, 2.3, 6.6], [30.0, 8.6, 2.1, 6.8], [36.6, 9.2, 2.4, 7.0], [43.0, 8.0, 2.1, 7.0], [51.0, 8.6, 2.2, 7.4]],
			[[36.6, 9.2, 2.3, 7.0], [36.9, 13.0, 2.7, 7.0], [36.9, 17.0, 3.0, 7.2], [37.0, 21.0, 2.7, 7.0], [38.0, 25.0, 2.4, 7.0], [43.0, 28.6, 2.2, 7.2], [51.0, 29.0, 2.3, 7.6]],
			[[37.6, 25.6, 2.0, 6.6], [32.6, 27.2, 1.6, 4.6], [28.6, 27.8, 0.7, 2.2]],
			[[9.8, 25.4, 2.0, 6.4], [15.0, 27.0, 1.6, 4.4], [19.4, 27.6, 0.7, 2.0]],
		],
		"streams": [[[25.6, 23.4, 0.7], [29.0, 22.6, 0.55], [32.0, 21.4, 0.55], [35.4, 21.0, 0.6]]],
		"pools": [[24.6, 23.8, 1.9]],
		"peaks": [[1.6, 1.4, 5.4, 8.0], [0.2, 9.8, 3.4, 5.0], [-0.2, 18.4, 2.8, 4.0], [16.4, 0.2, 3.9, 6.2], [26.6, -0.4, 3.2, 4.4], [36.6, 0.0, 3.8, 5.6], [47.4, 0.8, 3.4, 5.0]],
		"copses": [[17.4, 21.6, 1.7, 1.5], [33.6, 18.0, 0.9, 0.8], [31.0, 33.6, 2.0, 1.5], [10.0, 35.0, 1.8, 1.6], [42.6, 34.6, 1.8, 1.5]], "glades": [],
		"knolls": [[33.4, 11.7, 2.3, 0.75], [22.0, 38.0, 1.3, 0.6]],
		"bridges": [[16, 30, 43], [14, 4, 16], [4, 4, 16]],
		"spans": [[24, 4, 14], [4, 22, 34], [43, 22, 34], [42, 3, 12]],
		"grass": ["55864e", "6f9e5a", "95ab62"], "floor": ["375c30", "50743a"], "sand": ["d8cba4", "c0b184"], "bank": "857250", "bed": ["b8b290", "6d8674"],
		"layers": [[[0.2, "bamboo"], [0.34, "rain2"], [0.46, "banana"], [0.54, "canopy"]],
			[[0.36, "canopy"], [0.5, "rain"], [0.62, "bamboo"], [0.74, "tall"]],
			[[0.42, "canopy"], [0.64, "tall"], [0.78, "rain"]]],
		"low": [[0.48, "fern"], [0.6, "bush"], [0.7, "pitcher"], [0.82, "rock"]],
		"crag": ["canopy", "tall", "rain2"], "palms": 0.0,
		"waves": 0.0, "shallow": Color(0.62, 0.78, 0.7), "middle": Color(0.3, 0.52, 0.5), "deep": Color(0.12, 0.31, 0.34), "surf": 0.1, "rapid": 0.6, "strata": Color(0.96, 0.96, 1.0),
	},
]
static var site_id := 0
static var _s: Dictionary = SITES[0]
static var _riv: Array = SITES[0]["river"]
static var _pools: Array = SITES[0]["pools"]
static var _brook: Array = []
static var _shores: Array = []
static var _copses: Array = SITES[0]["copses"]
static var _glades: Array = SITES[0]["glades"]
static var _knolls: Array = []
static var _seg_a := PackedVector2Array()   # the rivers of "streams", cut into short straight pieces: from, to,
static var _seg_b := PackedVector2Array()
static var _seg_w := PackedVector2Array()   # half width at either end,
static var _seg_s := PackedFloat32Array()   # and how far down its river each piece begins
static var _seg_near: Array = []            # the pieces that come near each STREAM_CELL x STREAM_CELL block of tiles
static var _st_side := 0.0                  # of the last look at the streams: how far off the middle of the nearest one,
static var _st_along := 0.0                 # and how far down it
static var _mo := Vector2(2.0, 2.0)    # origin and scale of the landmark's own frame ("mark")
static var _ms := 1.25

static func use_site(n: int) -> void:
	_inland.fill(0)
	site_id = clampi(n, 0, SITES.size() - 1)
	_s = _scaled(SITES[site_id])
	L.settle(_s["id"])
	_riv = _s.get("river", [])
	_pools = _s["pools"]
	_brook = _s.get("brook", [])
	_shores = _s.get("shores", [])
	_copses = _s.get("copses", [])
	_glades = _s.get("glades", [])
	_knolls = _s.get("knolls", [])
	var m: Array = _s.get("mark", [0.0, 0.0, 1.0])
	_mo = Vector2(m[0], m[1])
	_ms = m[2]
	_lay_streams()
	Gorge.lay(_s)

const STREAM_CELL := 4      # tiles
const STREAM_FAR := 6.0     # beyond this distance from every stream nobody asks how far it is

## Rounds the rivers of "streams" into bends and sorts their pieces by where they lie, so that water_dist looks at a few.
static func _lay_streams() -> void:
	_seg_a = PackedVector2Array()
	_seg_b = PackedVector2Array()
	_seg_w = PackedVector2Array()
	_seg_s = PackedFloat32Array()
	_seg_near = []
	var list: Array = _s.get("streams", [])
	if list.is_empty():
		return
	for st: Array in list:
		var pts: Array[Vector3] = []
		for e: Array in st:
			pts.append(Vector3(e[0], e[2], e[1]))   # (x, half width, z)
		var along := 0.0
		var last := pts[0]
		for k in pts.size() - 1:
			var p0 := pts[maxi(k - 1, 0)]
			var p3 := pts[mini(k + 2, pts.size() - 1)]
			var n := maxi(2, int(ceil(Vector2(pts[k + 1].x - pts[k].x, pts[k + 1].z - pts[k].z).length() / 0.9)))
			for q in range(1, n + 1):
				var t := float(q) / n
				var p := 0.5 * ((2.0 * pts[k]) + (pts[k + 1] - p0) * t + (2.0 * p0 - 5.0 * pts[k] + 4.0 * pts[k + 1] - p3) * t * t + (3.0 * pts[k] - p0 - 3.0 * pts[k + 1] + p3) * t * t * t)
				_seg_a.append(Vector2(last.x, last.z))
				_seg_b.append(Vector2(p.x, p.z))
				_seg_w.append(Vector2(last.y, p.y))
				_seg_s.append(along)
				along += Vector2(p.x - last.x, p.z - last.z).length()
				last = p
	@warning_ignore("integer_division")
	var cells := N / STREAM_CELL
	for cz in cells:
		for cx in cells:
			var near := PackedInt32Array()
			var box := Rect2(cx * STREAM_CELL, cz * STREAM_CELL, STREAM_CELL, STREAM_CELL)
			for k in _seg_a.size():
				var reach := maxf(_seg_w[k].x, _seg_w[k].y) + STREAM_FAR
				if box.grow(reach).intersects(Rect2(_seg_a[k], Vector2.ZERO).expand(_seg_b[k]).grow(0.01)):
					near.append(k)
			_seg_near.append(near)

## Signed distance to the nearest of the "streams" (negative in the water); 99 far from all of them.
static func stream_dist(x: float, z: float) -> float:
	if _seg_near.is_empty():
		return 99.0
	@warning_ignore("integer_division")
	var cells := N / STREAM_CELL
	var near: PackedInt32Array = _seg_near[clampi(int(z / STREAM_CELL), 0, cells - 1) * cells + clampi(int(x / STREAM_CELL), 0, cells - 1)]
	var best := 99.0
	var p := Vector2(x, z)
	for k in near:
		var a := _seg_a[k]
		var ab := _seg_b[k] - a
		var ln2 := ab.length_squared()
		var t := clampf((p - a).dot(ab) / ln2, 0.0, 1.0)
		var w := _seg_w[k]
		var off := p - a - ab * t
		var d := off.length() - lerpf(w.x, w.y, t)
		if d < best:
			best = d
			_st_side = off.length() * (1.0 if ab.x * off.y - ab.y * off.x < 0.0 else -1.0)
			_st_along = _seg_s[k] + sqrt(ln2) * t
	if best < 90.0:   # no bank runs as if drawn with a ruler
		best += 0.2 * sin(x * 1.3 + z * 0.7) + 0.11 * sin(z * 2.9 - x * 1.7)
	return best

static func site() -> Dictionary:
	return _s

## A place's measures on this land. SITES is written for a land of 48 tiles; "was48" keeps the palace tile of that land.
static func _scaled(src: Dictionary) -> Dictionary:
	var d := src.duplicate(true)
	for k: String in ["ore", "istana", "rumah", "bridges", "ruins", "spans"]:   # whole tiles
		if d.has(k):
			d[k] = _times(d[k], true)
	for k: String in ["mark", "pools", "copses", "glades", "knolls", "bars", "shores", "brook", "streams", "green"]:
		if d.has(k):
			d[k] = _times(d[k], false)
	for k: String in ["z0", "half", "mouth"]:
		if d.has(k):
			d[k] = float(d[k]) * K
	if d.has("river"):
		var r: Array = d["river"]
		d["river"] = [r[0] * K, r[1] * K, r[2] * K, r[3] / K, r[4] * K, r[5] / K]
	if d.has("gorges"):   # (their depth is in tiles of this land)
		for g: Array in d["gorges"]:
			for e: Array in g:
				for q in 3:
					e[q] = float(e[q]) * K
	for e: Array in d.get("peaks", []):
		for q in 4:
			e[q] = float(e[q]) * K
	var v: Array = d["view"]
	d["view"] = [v[0] * K, v[1] * K, v[2]]
	d["was48"] = src["istana"]
	return d

static func _times(a: Array, whole: bool) -> Array:
	var out: Array = []
	for e: Variant in a:
		if e is Array:
			out.append(_times(e, whole))
		else:
			out.append(int(round(float(e) * K)) if whole else float(e) * K)
	return out

## A point written for the land of 48 tiles, on this one.
static func w2(x: float, z: float) -> Vector2:
	return Vector2(x, z) * K

## Does the land lie in pieces between rivers without a bridge, so that people cross by boat?
static func boats() -> bool:
	return _s.get("boats", false)

## A map point in the landmark's own coordinates, and back.
static func _loc(x: float, z: float) -> Vector2:
	return Vector2(x - _mo.x, z - _mo.y) / _ms

static func _out(x: float, z: float) -> Vector2:
	return _mo + Vector2(x, z) * _ms

## Saves from the time of the 32-tile land: where a tile of the old map lies on this one (the palace keeps its surroundings).
static func from_small(i: int, j: int) -> Vector2i:
	return Vector2i(clampi(i + int(_s["istana"][0]) - int(_s["was"][0]), 0, N - 1), clampi(j + int(_s["istana"][1]) - int(_s["was"][1]), 0, N - 1))

## The same for saves from the land of 48 tiles: the town moves as one piece, with its palace.
static func from_48(i: int, j: int) -> Vector2i:
	return Vector2i(clampi(i + int(_s["istana"][0]) - int(_s["was48"][0]), 0, N - 1), clampi(j + int(_s["istana"][1]) - int(_s["was48"][1]), 0, N - 1))

## A tile of a save made on a land of n tiles, on this one.
static func from_old(n: int, i: int, j: int) -> Vector2i:
	if n == N:
		return Vector2i(i, j)
	return from_small(i, j) if n < 48 else from_48(i, j)

var tiles := PackedByteArray()
var bridge := {}                      # Vector2i -> true (walkable water tiles)
var ferry := {}                       # Vector2i -> 1 a water tile the boats ply (Game.Lanes), 2 one under a landing's pier
var tufts := {}                       # tile index -> Array of [MultiMesh, stable plant index, transform]
var sun: DirectionalLight3D
var _plants := preload("res://scripts/plant_batches.gd").new()
var water_mat: ShaderMaterial        # the river, the ponds and the sea (Glimmer gives it the lights of the night)
var still = Later.of("still_water").new()          # what is seen in it
var _noise := FastNoiseLite.new()
var soft_tex: GradientTexture2D
var _noise_tex: ImageTexture           # shared by the ground, water and waterfall shaders
var _bridge_ends: Array[Vector2] = []
var snags: Array[Vector3] = []   # what a boat cannot pass in the water: rocks, limestone stacks, moored boats [x, z, radius]
var stones: Array[Vector3] = []  # ...and the stones in a stream, which only slow it
var bridge_lamps: Array[Vector3] = []   # where the lanterns of the bridges hang (their light on the water: Glimmer)
var _decks: Array = []                 # stand: [west end, east end, z] of every bridge
var _home := {}                        # land that can be reached from the palace without crossing a bridge
var _edge: Array[Vector2i] = []        # forest tiles on that side with open ground beside them
var deposits: Array[Vector2i] = []     # top-left tile of every tin deposit
var _ore := {}                         # tile index -> deposit number
var _ore_view := {}                    # tiles where a tall plant would hide a deposit
var _ore_used := {}                    # deposit number -> true while a mine stands on it
var _fellable := {}                    # jungle tiles whose trees may be cut
var _opened := {}                      # tile index -> true: jungle the player has had cleared for good (meadow now)
var _ground := {}                      # chunk (in tiles) -> [MeshInstance3D, vertices, normals, colours, uv, uv2, indices]
var _ground_mat: ShaderMaterial
var _marks: MultiMesh                  # the tiles marked for clearing
var _cleared := {}                     # tile index -> true while its trees are down
var _paved := {}                       # cleared tiles with a road on them (no stumps showing)
var _regrowing := {}                   # tile index -> Tween
var turned := PackedInt32Array()       # tiles where trees or the room beside them have changed since the woodcutters last looked (Woods)
var _litter: Array[MultiMeshInstance3D] = []
var _ore_mm: MultiMesh
var _stump_mm: MultiMesh
var _patch_mm: MultiMesh
var _pal := {}                         # this site's ground colours
var _mark: Node3D                      # the landmark's frame: its meshes hang here in their own coordinates
var look                         # roads, wear and lamplight on the ground

static func river_x(z: float) -> float:
	if _riv.is_empty():
		return 0.0
	return _riv[0] + _riv[1] * sin((z - _riv[2]) * _riv[3]) + _riv[4] * sin(z * _riv[5])

## Centre line of the tributary, which comes in from the north and meets the river at z = brook[2].
static func brook_x(z: float) -> float:
	return _brook[0] + _brook[1] * pow(maxf(0.0, 1.0 - z / _brook[2]), 0.85) + 0.45 * K * sin(z * 0.8 / K)

static func hill(x: float, z: float) -> float:
	var h := 0.0
	var q := _loc(x, z)
	match site_id:
		0:   # the hill of the falls, and a higher forested one behind it
			var hd := q.distance_to(Vector2(2.4, 2.4))
			h = 3.7 * smoothstep(5.5, 2.4, hd) + 0.5 * smoothstep(3.0, 0.5, hd)
			h = maxf(h, 5.4 * smoothstep(5.2, 1.0, q.distance_to(Vector2(-0.9, -0.9))))
		1:   # forested skirts of the mountain, a western ridge, the terraced spur and a hill in the east
			h = 4.4 * smoothstep(6.6, 2.4, q.y + 0.4 * sin(q.x * 0.9)) * smoothstep(21.6, 16.0, q.x)
			h = maxf(h, 1.9 * smoothstep(4.2, 0.6, q.x + 1.4) * smoothstep(19.0, 9.0, q.y))
			h = maxf(h, 2.4 * smoothstep(4.6, 1.2, q.distance_to(Vector2(36.4, 0.4))))
			h = maxf(h, _terrace(x, z) / _ms - 0.05)
		2:   # feet of the limestone range
			h = 1.5 * smoothstep(4.4, 1.4, q.y + 0.5 * sin(q.x * 1.1)) * smoothstep(5.6, 8.0, q.x) * smoothstep(32.0, 25.0, q.x)
		4:   # steep forested bank under the pinnacles
			h = 2.0 * smoothstep(4.6, 1.2, q.y + 0.5 * sin(q.x * 0.9)) * smoothstep(8.5, 11.5, q.x)
		5:   # the ground under the limestone wall (the wall itself is a landmark); none where the caves go in
			var f := cliff_z(x)
			if z < f + 0.1 * K:   # (cliff_top is in tiles of this land; h is in the landmark's own measure)
				h = 0.7 * cliff_top(x) / K * smoothstep(f + 0.1 * K, f - 0.7 * K, z) * smoothstep(0.1 * K, 1.5 * K, z) * smoothstep(0.93, 1.06, cave_at(x, z))
		7:   # the tea hills
			h = _steps(tea_raw(x, z)) / K   # (tea_raw is in tiles of this land; h is in the landmark's own measure)
		9:   # a forested hill behind the lake
			h = 2.8 * smoothstep(7.0, 1.5, q.distance_to(Vector2(1.5, 1.5)))
		10:   # Gunung Jerai
			h = 6.2 * smoothstep(11.6 * K, 2.0 * K, jerai(x, z))
		11:   # the peaks behind the villages
			h = Bengoh.peaks(x, z)
	h *= _ms
	for k: Array in _knolls:
		h = maxf(h, k[3] * smoothstep(k[2], k[2] * 0.35, Vector2(x - k[0], z - k[1]).length()))
	return h

const BELIAN := Vector3(16.5 * K, 8.5 * K, 10.4)   # the great ironwood of the Rajang: x, z, height
const TERRACE := [27.2, 0.0, 5.0, 0.34, 6]   # centre x, z, outer radius, step height, number of steps (landmark frame)
## Outer radius of terrace step k in direction a (radians): each one bulges a little differently.
static func terrace_r(k: int, a: float) -> float:
	return TERRACE[2] - k * 0.78 + 0.16 * sin(a * 3.0 + k * 0.9) + 0.1 * sin(a * 7.0 - k * 1.7)

static func _terrace(x: float, z: float) -> float:
	var q := _loc(x, z) - Vector2(TERRACE[0], TERRACE[1])
	var r := q.length()
	if r > 6.0:
		return 0.0
	var a := atan2(q.y, q.x)
	for k in range(int(TERRACE[4]) - 1, -1, -1):
		if r < terrace_r(k, a):
			return (k + 1) * TERRACE[3] * _ms
	return 0.0

# ---- Cameron Highlands: hills cut into steps for the tea ----
const TEA_STEP := 0.4
const TEA_TOP := 3.5 * K    # above this the mossy forest is left standing

## The tea hills before they are cut into steps: a ridge along the north and a range down the west.
static func tea_raw(x: float, z: float) -> float:
	var u := x / K   # (written for the land of 48 tiles; the hills are as much larger as the land is, their steps are not)
	var w := z / K
	var h := 4.8 * smoothstep(9.2, 1.6, w + 1.1 * sin(u * 0.42) + 0.5 * sin(u * 1.1 + 1.0))
	h = maxf(h, 3.6 * smoothstep(1.0, 0.25, Vector2((u - 2.5) / 8.0, (w - 19.0) / 8.5).length()))
	h = maxf(h, 2.9 * smoothstep(1.0, 0.25, Vector2((u - 3.5) / 7.0, (w - 34.5) / 6.5).length()))
	return K * h * smoothstep(1.1, 3.4, absf(x - river_x(z)) / K)   # the stream has cut itself a way through

static func _steps(raw: float) -> float:
	var k := raw / TEA_STEP
	return (floorf(k) + smoothstep(0.72, 1.0, k - floorf(k))) * TEA_STEP

# ---- Lembah Bujang ----
## Distance from the top of Gunung Jerai, which fills the north-west corner.
static func jerai(x: float, z: float) -> float:
	var u := x / K
	var w := z / K
	return K * (Vector2(u - 3.0, (w - 2.0) * 1.15).length() + 0.5 * sin(atan2(w - 2.0, u - 3.0) * 7.0))

## How far outside the green heart of a sand island a point is (negative on the grass; 99 where there is none).
static func green(x: float, z: float) -> float:
	if not _s.has("green"):
		return 99.0
	var g: Array = _s["green"]
	return Vector2(x - g[0], z - g[1]).length() - g[2] + K * (0.6 * sin(x / K * 0.9 + 1.0) + 0.5 * sin((z * 1.1 + x * 0.4) / K))

static func _on_ruin(x: float, z: float) -> bool:
	for r: Array in _s.get("ruins", []):
		if x >= r[0] and x < r[0] + r[2] and z >= r[1] and z < r[1] + r[3]:
			return true
	return false

# ---- Gua Niah: the limestone wall along the north and the caves in it ----
## The caves: middle x, half width at the ground, height of the arch, how far in it goes, z of the wall there.
## The first is the Great Cave; the river comes out of the second.
const MOUTHS := [[25.0 * K, 5.0 * K, 5.0 * K, 4.4 * K, 7.3 * K], [9.9 * K, 1.8 * K, 1.5 * K, 1.9 * K, 7.5 * K]]

## Where the foot of the wall runs (z for an x).
static func cliff_z(x: float) -> float:
	var u := x / K   # (written for the land of 48 tiles, like the edges of the forest)
	var f := K * (7.4 + 0.45 * sin(u * 0.45 + 0.5) + 0.2 * sin(u * 1.3))
	for m: Array in MOUTHS:
		f = lerpf(f, m[4], smoothstep(m[1] + 2.2 * K, m[1] + 0.3 * K, absf(x - m[0])))
	return f

## How high its lip stands.
static func cliff_top(x: float) -> float:
	var u := x / K
	return K * (6.9 + 0.9 * sin(u * 0.37 - 0.4) + 0.45 * sin(u * 0.95)) * smoothstep(-1.0, 4.0, u) * smoothstep(47.0, 41.5, u)

## The top of the wall behind its lip, where trees stand on it; -1 off it.
static func cliff_roof(x: float, z: float) -> float:
	var f := cliff_z(x)
	if z > f - 0.9 * K or z < 1.5 * K or cliff_top(x) < 2.0 * K:
		return -1.0
	var u := x / K
	var w := z / K
	return cliff_top(x) * (1.0 + 0.05 * sin(u * 1.1 + w * 1.7)) + K * (0.3 * smoothstep(f - 0.9 * K, f - 2.4 * K, z) * smoothstep(1.5 * K, 2.6 * K, z) + 0.35 * absf(sin(u * 1.9 + w * 0.8)))

## How far inside a cave a point is: 0 at the middle of its mouth, 1 at its rim and at its far end, more outside.
static func cave_at(x: float, z: float) -> float:
	var best := 9.0
	for m: Array in MOUTHS:
		var v: float = (m[4] - z) / m[3]
		if v > -0.05:
			best = minf(best, Vector2((x - m[0]) / m[1], maxf(v, 0.0)).length())
	return best

## Distance inland from the coast (ignoring rivers and small ripples of the shoreline).
static func shore(x: float, z: float) -> float:
	if _shores.is_empty():
		return SEA_Z - z
	# an island: sea on the west and east as well, with rounded corners
	var r := 6.0 * K
	var q := Vector2(maxf(_shores[0] + r - x, x - _shores[1] + r), z - SEA_Z + r)
	if _shores.size() > 2:   # sea in the north as well, and a coast with a bay or two in it
		q.y = maxf(q.y, _shores[2] + r - z)
		return r - Vector2(maxf(q.x, 0.0), maxf(q.y, 0.0)).length() - minf(maxf(q.x, q.y), 0.0) + K * (0.85 * sin(x / K * 0.24 + 0.7) * sin(z / K * 0.22 + 0.5) + 0.3 * sin((x * 0.61 - z * 0.47) / K))
	return r - Vector2(maxf(q.x, 0.0), maxf(q.y, 0.0)).length() - minf(maxf(q.x, q.y), 0.0)

## How much the water nearest to a point is the open sea (1) and not a river, a pond or a lake (0), given water_dist
## there: waves break on the one and not on the others, and where a river runs into the sea the one eases into the other.
static func sea_w(x: float, z: float, wd: float) -> float:
	var sea: float
	if _shores.is_empty():
		sea = SEA_Z + 0.25 * sin(x * 0.55) - z - (Bengoh.bay(x) if Gorge.on else 0.0)
	else:
		sea = shore(x, z) + 0.25 * sin(x * 0.55) + 0.3 * sin(z * 0.7) * smoothstep(SEA_Z - 1.0, SEA_Z - 4.0, z)
	return smoothstep(0.75, 0.2, sea - wd)   # (the sea is never nearer than the nearest water)

## Is the sea shore of this place a beach with surf on it (and not the green bank of a great river or a lake)?
static func sea_beach() -> bool:
	return float(_s.get("waves", 0.0)) >= 0.3

## Signed distance to open water; negative inside the river, pond or sea.
static func water_dist(x: float, z: float) -> float:
	var d := 99.0
	if not _riv.is_empty() and z > _s["z0"]:
		d = absf(x - river_x(z)) - _s["half"] - _s["mouth"] * smoothstep(SEA_Z - 5.0 * K, SEA_Z + 0.5, z)
	if not _brook.is_empty() and z < _brook[2]:
		d = minf(d, absf(x - brook_x(z)) * 0.8 - _brook[3])
	if not _seg_near.is_empty():
		d = minf(d, stream_dist(x, z))
	for p: Array in _s.get("bars", []):
		# drawn out and bent by the current: a blunt head upstream, a long tail, a bitten edge
		var u: float = (z - p[1]) / p[3]
		var q: float = x - p[0] - 0.42 * p[2] * sin(u * 1.9 + p[1])
		var wide: float = p[2] * (1.0 - 0.34 * u) * (1.0 + 0.2 * sin(z * 2.9 + p[0]) * (0.6 + 0.4 * sin(x * 4.0)) + 0.1 * sin(z * 6.1 + x * 2.0))
		d = maxf(d, 0.8 * K * (1.0 - Vector2(q / wide, u * (1.1 if u < 0.0 else 0.94)).length()))
	for k in _pools.size():
		var p: Array = _pools[k]
		var wob := 0.14 * sin(x * 1.7 + z * 0.6) + 0.1 * sin(z * 2.3 - x) if k > 0 or site_id > 2 else 0.0   # no pond is quite round
		d = minf(d, Vector2(x - p[0], z - p[1]).length() - p[2] + wob)
	if _shores.is_empty():
		d = minf(d, SEA_Z + 0.25 * sin(x * 0.55) - z - (Bengoh.bay(x) if Gorge.on else 0.0))
	else:
		d = minf(d, shore(x, z) + 0.25 * sin(x * 0.55) + 0.3 * sin(z * 0.7) * smoothstep(SEA_Z - 1.0, SEA_Z - 4.0, z))
	if Gorge.on:   # a stream ends where it falls over the edge
		d = maxf(d, -Gorge.LIP - Gorge.dist(x, z))
	return d

## Is a point nearer to the water than `d` (at most 0.5)? The same as water_dist(x, z) < d, which has a dozen sines in it: a
## tile whose middle is far from all water is known by that, once and for all (walkers ask at every step of their way).
static func by_water(x: float, z: float, d: float) -> bool:
	if x < 0.0 or z < 0.0 or x >= N or z >= N:
		return water_dist(x, z) < d
	var k := int(z) * N + int(x)
	var far := _inland[k]
	if far == 0:
		far = 2 if water_dist(int(x) + 0.5, int(z) + 0.5) > 2.4 else 1
		for end: float in [_s["z0"] if not _riv.is_empty() else -9.0, _brook[2] if not _brook.is_empty() else -9.0]:   # (where a river begins or ends, that jumps)
			if absf(z - end) < 1.6:
				far = 1
		_inland[k] = far
	return far == 1 and water_dist(x, z) < d

static var _inland := _new_inland()   # tile by tile: 0 not known yet, 1 by the water, 2 far from it
static func _new_inland() -> PackedByteArray:
	var out := PackedByteArray()
	out.resize(N * N)
	return out

## How deep inside the forest a point is (negative = open country). wild: the great forest alone, without the
## groves that stand in the meadow (those are `grove`).
static func forest(x: float, z: float, wild := false) -> float:
	var f := -99.0
	var u := x / K   # the edges are written for the land of 48 tiles
	var w := z / K
	match site_id:
		0:
			f = maxf(K * (8.7 + 0.6 * sin(u * 0.55) + 0.25 * sin(u * 1.7) - w), river_x(z) - 1.2 * K - x)
		1:
			f = maxf(river_x(z) - 1.2 * K - x, K * (8.8 + 0.6 * sin(u * 0.8) - w))
		2:
			f = K * (7.6 + 0.65 * sin(u * 0.55) + 0.3 * sin(u * 1.6) - w)
		3:
			f = maxf(river_x(z) - _s["half"] - x, K * (6.6 + 0.8 * sin(u * 0.6) - w))
			if z < _brook[2]:
				f = maxf(f, minf(x - river_x(z) - _s["half"], (brook_x(z) - x) * 0.8 - _brook[3]))   # the wedge between the two rivers
		4:   # the forest closes in from three sides
			f = maxf(river_x(z) - _s["half"] - x, K * (7.4 + 0.7 * sin(u * 0.7) - w))
			f = maxf(f, K * (u - 42.6 - 0.7 * sin(w * 0.9) - 6.0 * smoothstep(27.0, 36.0, w)))
		5:   # a belt under the wall, and the far bank of the river
			f = maxf(cliff_z(x) + K * (2.3 + 0.5 * sin(u * 0.7)) - z, river_x(maxf(z, 8.0 * K)) - _s["half"] - 0.5 * K - x)
		6:   # the head of the land where the river parts, and the two edges of the map
			f = K * maxf(10.4 + 0.8 * sin(u * 0.6) - w, maxf(3.6 + 0.7 * sin(w * 0.6) - u, u - 44.6 - 0.7 * sin(w * 0.8)))
		7:   # the hills are tea: the forest that is left stands along the east
			f = K * (u - 41.6 - 0.8 * sin(w * 0.7))
		8:   # a grove of coconut palms across the north of the island
			f = minf(K * (12.4 + 0.8 * sin(u * 0.5) - w), shore(x, z) - 2.0 * K)
		9:   # round the north and west, and a strip in the east
			f = K * maxf(7.4 + 0.8 * sin(u * 0.6) - w, maxf(5.4 + 0.7 * sin(w * 0.6) - u, u - 45.6 - 0.6 * sin(w * 0.8)))
		10:   # the skirts of the mountain, a thin belt in the north, and all of the far bank
			f = maxf(14.2 * K - jerai(x, z), K * maxf(5.2 + 0.6 * sin(u * 0.7) - w, u - 43.2 - 0.7 * sin(w * 0.8)))
		11:   # the feet of the peaks, and a belt round the far mountains
			f = Bengoh.woods(x, z)
	for g: Array in _glades:
		f = minf(f, minf(g[2], g[3]) * (Vector2((x - g[0]) / g[2], (z - g[1]) / g[3]).length() - 1.0))
	if wild:
		return f   # (for the ear: the jungle of a new kampung is felled in time, see Sfx._jungle_near)
	f = maxf(f, _copse(x, z))
	return maxf(f, _wild(x, z)) if wild_on else f

static var wild_on := true   # a new kampung begins in the jungle: only a glade round the palace is open ground
const GLADE := 10.0          # radius of that glade, in tiles

## The jungle that covers the open country of a new kampung, as forest() gives it: how far inside it a point is.
## The glade round the palace, the banks of the water and the beach stay open, and there is a small clearing here and there.
static func _wild(x: float, z: float) -> float:
	var q := Vector2(x - float(_s["istana"][0]) - 3.0, z - float(_s["istana"][1]) - 2.6)
	var a := atan2(q.y, q.x)
	var f := q.length() - GLADE - 1.3 * sin(a * 3.0 + site_id * 1.7) - 0.6 * sin(a * 7.0 + 1.0)
	var g := sin(x * 0.43 + site_id) * sin(z * 0.39 + 1.7) + 0.35 * sin((x + z) * 0.21)
	f = minf(f, (0.9 - g) * 5.0)
	f = minf(f, water_dist(x, z) - 1.8)
	if Gorge.on:
		f = minf(f, Bengoh.rim(x, z))
	return minf(f, shore(x, z) - 2.4 * K - 0.8)

## The same for the groves alone.
static func _copse(x: float, z: float) -> float:
	var f := -99.0
	for c: Array in _copses:
		f = maxf(f, minf(c[2], c[3]) * (1.0 - Vector2((x - c[0]) / c[2], (z - c[1]) / c[3]).length()) + 0.25 * sin(x * 1.9 + z * 1.3))
	return f

## How deep inside a grove of the meadow a point is (negative = outside, by about that many tiles).
static func grove(x: float, z: float) -> float:
	return _copse(x, z)

# ---------- for the ear (Sfx): each kind of water apart ----------

## Distance to the bank of the main river (negative on the water, 99 where there is none).
static func river_dist(x: float, z: float) -> float:
	var d := 99.0
	if not _seg_a.is_empty():   # (a land of many rivers: the nearest of its arms)
		d = stream_dist(x, z)
		if Gorge.on:   # (it ends where it falls over the edge: water_dist)
			d = maxf(d, -Gorge.LIP - Gorge.dist(x, z))
	if _riv.is_empty() or z <= _s["z0"]:
		return d
	return minf(d, absf(x - river_x(z)) - _s["half"] - _s["mouth"] * smoothstep(SEA_Z - 5.0 * K, SEA_Z + 0.5, z))

## The same for the tributary brook.
static func brook_dist(x: float, z: float) -> float:
	if _brook.is_empty() or z >= _brook[2]:
		return 99.0
	return absf(x - brook_x(z)) * 0.8 - _brook[3]

## Distance to the edge of the nearest still water: the ponds of the meadow and the mangrove creek (not the pool under the falls).
static func pond_dist(x: float, z: float) -> float:
	var d := 99.0
	for k in range(1 if site_id <= 1 or site_id == 5 else 0, _pools.size()):   # (Gua Niah: nor the pool where the river leaves its cave)
		var p: Array = _pools[k]
		d = minf(d, Vector2(x - p[0], z - p[1]).length() - p[2])
	return d

## Whether this place has a river at all (Pulau Langkawi has only its lake and a pond).
static func has_river() -> bool:
	return not _riv.is_empty() or not _seg_a.is_empty()

## Whether this place has any such still water.
static func has_pond() -> bool:
	return _pools.size() > (1 if site_id <= 1 or site_id == 5 else 0)

## Where the waterfall drops into its pool (x, z); far off the map where this place has none.
static func fall_at() -> Vector2:
	if site_id > 1 or _pools.is_empty():
		return Vector2(-999.0, -999.0)
	return Vector2(_pools[0][0], _pools[0][1])

## Places where the water runs white over stones: [x, z, strength].
static func rapids() -> Array:
	var out := []
	match site_id:
		1:
			for r: float in RAPIDS:
				out.append(Vector3(river_x(r), r, 1.0))
		3:
			for r: float in [4.6 * K, 6.4 * K, 8.2 * K]:
				out.append(Vector3(brook_x(r), r, 1.0))
		4:
			for r: float in [3.5 * K, 6.5 * K]:
				out.append(Vector3(river_x(r), r, 0.8))
		5:   # where the river comes out of its cave
			out.append(Vector3(river_x(9.0 * K), 9.0 * K, 0.8))
		7:   # down through the gap in the ridge
			for r: float in [2.5 * K, 5.5 * K, 8.5 * K]:
				out.append(Vector3(river_x(r), r, 0.9))
	return out

func height(x: float, z: float) -> float:
	return _height(x, z, water_dist(x, z), hill(x, z))

func _height(x: float, z: float, wd: float, hl: float) -> float:
	var h: float
	if wd < 0.0:
		h = -0.55 * smoothstep(0.0, 0.9, -wd)
	else:
		h = 0.0
	if hl > 0.0:
		h += hl * (1.0 + 0.16 * _noise.get_noise_2d(x * 9.0, z * 9.0))
	if Gorge.on:
		h -= Gorge.drop(x, z)
	return h

## Height agents stand at (bridges lift them over the water).
func walk_y(x: float, z: float) -> float:
	for e: Array in _decks:   # stand: up the ramp, over the arch and down again
		if absf(z - e[2]) < 0.46 and x > e[0] and x < e[1]:
			var o := minf(x - e[0], e[1] - x)
			return 0.015 + 0.09 * smoothstep(0.0, 0.5, o) + 0.03 * sin((x - e[0]) / (e[1] - e[0]) * PI)
	if Gorge.on:
		var over := Gorge.deck_at(x, z)
		if over != null:
			return Gorge.foot(over, x, z)
	var t := Vector2i(int(floor(x)), int(floor(z)))
	if bridge.has(t):
		return 0.13 if not Gorge.on else 0.05
	if ferry.has(t) and water_dist(x, z) < 0.0:
		return BOAT_Y   # in a boat (or on the pier of the landing, see Agents.ground_y)
	return maxf(height(x, z), WATER_Y - 0.12)

func tile(i: int, j: int) -> int:
	if i < 0 or j < 0 or i >= N or j >= N:
		return ROCK
	var k := j * N + i
	if _ore.has(k):
		return ORE
	if _cleared.has(k):
		return CLEARED
	return tiles[k]

func buildable(i: int, j: int) -> bool:
	var t := tile(i, j)
	return (t == GRASS or t == SAND) and not bridge.has(Vector2i(i, j))

func walkable(i: int, j: int) -> bool:
	var t := tile(i, j)
	return t == GRASS or t == SAND or t == JUNGLE or t == CLEARED or t == CAVE or bridge.has(Vector2i(i, j)) or ferry.has(Vector2i(i, j))

## walkable() for the whole land at once, one byte a tile (row by row).
func walk_map() -> PackedByteArray:
	var out := PackedByteArray()
	out.resize(N * N)
	for k in N * N:
		var t := tiles[k]
		if t == GRASS or t == SAND or t == JUNGLE or t == CAVE:
			out[k] = 1
	for k: int in _cleared:
		out[k] = 1
	for k: int in _ore:
		out[k] = 0
	for t: Vector2i in bridge:
		out[t.y * N + t.x] = 1
	for t: Vector2i in ferry:
		out[t.y * N + t.x] = 1
	return out

func near_water(i: int, j: int, w: int, d: int) -> Vector2i:
	# returns the direction (unit vector) to adjacent water for a footprint, or ZERO
	for dir: Vector2i in [Vector2i(0, 1), Vector2i(-1, 0), Vector2i(1, 0), Vector2i(0, -1)]:
		var cnt := 0
		var total := w if dir.y != 0 else d
		for k in total:
			var ti := (i + k) if dir.y != 0 else (i - 1 if dir.x < 0 else i + w)
			var tj := (j - 1 if dir.y < 0 else j + d) if dir.y != 0 else (j + k)
			if tile(ti, tj) == WATER and not bridge.has(Vector2i(ti, tj)):
				cnt += 1
		if cnt * 2 >= total:
			return dir
	return Vector2i.ZERO

func _init() -> void:
	_noise.seed = 7
	_noise.frequency = 0.08
	tiles.resize(N * N)
	for j in N:
		for i in N:
			var x := i + 0.5
			var z := j + 0.5
			var t := GRASS
			if Gorge.on and Gorge.dist(x, z) < 0.2:
				t = GORGE
			elif water_dist(x, z) < 0.12 or _on_bar(x, z):
				t = WATER
			elif hill(x, z) > 0.3 * K:
				t = ROCK
			elif (z > SEA_Z - 2.4 * K) if _shores.is_empty() else (shore(x, z) < float(_s.get("beach", 2.4 * K)) and (shore(x, z) < 2.4 * K or (forest(x, z) <= 0.0 and green(x, z) > 0.0))):
				t = SAND   # (an island that is sand nearly all through: its groves stand in the sand)
			elif site_id == 5 and z < cliff_z(x) + 0.2 * K and cave_at(x, z) < 0.9:
				t = CAVE
			elif forest(x, z) > 0.0:
				t = JUNGLE
			tiles[j * N + i] = t
	for r: Array in _s.get("ruins", []):
		for dj in int(r[3]):
			for di in int(r[2]):
				tiles[(int(r[1]) + dj) * N + int(r[0]) + di] = ROCK
	# the trunks of the landmark trees
	for g: Vector3 in ([] if site_id < 3 or site_id > 4 else (GIANTS if site_id == 3 else [BELIAN])):
		tiles[int(g.y) * N + int(g.x)] = ROCK
	for d: Array in _s["ore"]:
		for dj in 4:
			for di in 4:
				_ore_view[(d[1] + dj) * N + d[0] + di] = true
				if di < 2 and dj < 2:
					_ore[(d[1] + dj) * N + d[0] + di] = deposits.size()
		deposits.append(Vector2i(d[0], d[1]))
	if Gorge.on:
		Gorge.lay_bridges(self)
		Gorge.shut_ledges(self)
	for e: Array in _s["bridges"]:
		var j: int = e[0]
		for i in range(e[1], e[2]):
			if tile(i, j) == WATER:
				bridge[Vector2i(i, j)] = true
				if tile(i - 1, j) != WATER:
					_bridge_ends.append(Vector2(i - 0.2, j + 0.5))
				if tile(i + 1, j) != WATER:
					_bridge_ends.append(Vector2(i + 1.2, j + 0.5))
	_find_home_side()
	# trees that may be felled: not the two outer rows, the landmarks' surroundings or the bridge approaches
	for j in range(2, N - 2):
		for i in range(2, N - 2):
			if tile(i, j) == JUNGLE and _open_view(i + 0.5, j + 0.5) != 2:
				_fellable[j * N + i] = true
	for e: Vector2 in _bridge_ends:
		for dj in range(-1, 2):
			for di in range(-1, 2):
				_fellable.erase((int(e.y) + dj) * N + int(floor(e.x)) + di)
	for k: String in ["grass", "floor", "sand", "bed"]:
		_pal[k] = (_s[k] as Array).map(func(h: String) -> Color: return Props._g(h))
	_pal["bank"] = Props._g(_s["bank"])
	_pal["trod"] = Props._g("b08f5e")
	_pal["rock"] = [Props._g("83796a"), Props._g("6a6256"), Props._g("5d7a3a")]
	soft_tex = GradientTexture2D.new()
	var g := Gradient.new()
	g.set_color(0, Color(1, 1, 1, 1))
	g.set_color(1, Color(1, 1, 1, 0))
	g.add_point(0.4, Color(1, 1, 1, 0.5))
	soft_tex.gradient = g
	soft_tex.fill = GradientTexture2D.FILL_RADIAL
	soft_tex.fill_from = Vector2(0.5, 0.5)
	soft_tex.fill_to = Vector2(1.0, 0.5)
	soft_tex.width = 64
	soft_tex.height = 64

func _find_home_side() -> void:
	var start := Vector2i(int(_s["istana"][0]), int(_s["istana"][1]))
	var todo: Array[Vector2i] = [start]
	_home[start] = true
	while not todo.is_empty():
		var p: Vector2i = todo.pop_back()
		for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var q := p + d
			if tile(q.x, q.y) == JUNGLE and tile(p.x, p.y) == GRASS and _copse(q.x + 0.5, q.y + 0.5) < 0.0 and not _edge.has(q):
				_edge.append(q)
			if _home.has(q) or not walkable(q.x, q.y) or bridge.has(q):
				continue
			_home[q] = true
			todo.append(q)

## True for forest where woodcutters may go without a long walk over a bridge.
func wood_ok(i: int, j: int) -> bool:
	return _home.has(Vector2i(i, j))

## Where a tiger or the white mousedeer steps out of the forest.
## (the arguments are only a fallback: every site knows its own forest edge)
func wild_edge(x0: float, x1: float, z: float) -> Vector2:
	if _edge.is_empty():
		return Vector2(randf_range(x0, x1), z)
	var t := _edge[0]
	for k in 12:
		t = _edge[randi() % _edge.size()]
		if tile(t.x, t.y) == JUNGLE:
			break
	return Vector2(t.x + 0.5, t.y + 0.5)

var turf          # the short grass of the lawns, seen from close by
var outland: Outland  # and what lies beyond the edge of the land
var _cut: MeshInstance3D     # the water's cut sides, as long
var _water: MeshInstance3D
var _water_laid: Array = []  # what its mesh is made of, until the water beyond the edge has joined it
var _stand: MeshInstance3D   # the cut sides' stones and roots, and the wooden stand, until the land beyond is there
signal built            # the land stands (at once, unless a loading screen is drawn between its pieces)
var whole := false

func _ready() -> void:
	_noise_tex = _make_noise()
	look = Later.of("look").new()
	add_child(look)
	look.set_lawn(_pal["grass"])
	look.bind(MB.mat_solid)
	look.bind(MB.mat_leaf)
	look.bind(MB.mat_fire)
	look.bind(MB.mat_cold)
	look.bind(MB.mat_solid_see)
	look.bind(MB.mat_leaf_see)
	look.bind(MB.mat_crown)
	look.bind(MB.mat_crown_see)
	_mark = Node3D.new()
	_mark.position = Vector3(_mo.x, 0, _mo.y)
	_mark.scale = Vector3.ONE * _ms
	add_child(_mark)
	# (with a loading screen up, a frame is drawn between the pieces: Loading.step; without one nothing waits)
	await _build_ground()
	await Loading.step("water")
	_build_water()
	if site_id <= 1:
		_build_fall()
		_build_cliff()
	_build_bridges()
	await Loading.step("trees")
	await _build_plants()
	turf = Turf.new(self)
	RenderingServer.frame_pre_draw.connect(_cull_plants)
	_index_plants()   # stand
	await Loading.step("sights")
	match site_id:
		0: _build_landmarks()
		1: _landmarks_kinabalu()
		2: _landmarks_langkawi()
		3: _landmarks_negara()
		4: _landmarks_rajang()
		5: _landmarks_niah()
		6: _landmarks_kinabatangan()
		7: _landmarks_cameron()
		8: _landmarks_redang()
		9: _landmarks_chini()
		10: _landmarks_bujang()
		11: Bengoh.build(self)
	_build_slab_dressing()
	_build_clearings()
	if not Stumble.all and not Stumble.plain.has("outland") and not Stumble.plain.has("water"):   # (a phone that has fallen over either keeps the cut sides and the stand: the older water knows nothing of a far side)
		outland = Outland.new(self)
		add_child(outland)
	else:
		_water_laid = []
	whole = true
	built.emit()

# ---------- shared look ----------

## One small tiling texture feeds the ground, water and waterfall shaders:
## R soft noise, G distance to the edge of a pebble-like cell, B / A slope of R.
func _make_noise() -> ImageTexture:
	var n := 256
	var soft := FastNoiseLite.new()
	soft.seed = 11
	soft.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	soft.frequency = 0.022
	soft.fractal_octaves = 4
	var cell := FastNoiseLite.new()
	cell.seed = 5
	cell.noise_type = FastNoiseLite.TYPE_CELLULAR
	cell.frequency = 0.05
	cell.fractal_type = FastNoiseLite.FRACTAL_NONE
	cell.cellular_return_type = FastNoiseLite.RETURN_DISTANCE2_SUB
	var a := soft.get_seamless_image(n, n).get_data()
	var c := cell.get_seamless_image(n, n).get_data()
	var out := PackedByteArray()
	out.resize(n * n * 4)
	for y in n:
		var row := y * n
		var below := ((y + 1) % n) * n
		for x in n:
			var i := row + x
			var h := a[i]
			var o := i * 4
			out[o] = h
			out[o + 1] = c[i]
			out[o + 2] = clampi(128 + (a[row + (x + 1) % n] - h) * 9, 0, 255)
			out[o + 3] = clampi(128 + (a[below + x] - h) * 9, 0, 255)
	var img := Image.create_from_data(n, n, false, Image.FORMAT_RGBA8, out)
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)

func _shader(path: String) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load(path)
	m.set_shader_parameter("noise_tex", _noise_tex)
	if look:
		look.bind(m)
	for k: String in ["shallow", "middle", "deep", "surf", "waves", "rapid", "strata"]:   # shaders ignore the ones they do not have
		if _s.has(k):
			m.set_shader_parameter(k, _s[k])
	return m

## Where the cascade runs: s = distance down the hill's front (site 0: the diagonal), w = offset to the right of it.
static func _fall_pt(s: float, w: float, y: float) -> Vector3:
	if site_id == 1:
		return Vector3(6.35 + s * 0.31 + w * 0.955, y, s - w * 0.296)
	return Vector3(s + w * 0.7071, y, s - w * 0.7071)

## Height of the ground as drawn: height() plus gentle modelling that never lifts buildable land.
func _look_h(x: float, z: float) -> float:
	var wd := water_dist(x, z)
	var hl := hill(x, z)
	var h := _height(x, z, wd, hl)
	var n := _noise.get_noise_2d(x * 5.0 + 90.0, z * 5.0)
	if wd > 0.3 and hl < 0.05:
		var j := smoothstep(0.85, 1.0, smoothstep(-0.4, 0.6, forest(x, z)))   # mounds only inside the forest
		h += lerpf(-0.012 * (1.0 + n), 0.045 * maxf(n, -0.2), j) * smoothstep(0.3, 0.7, wd)
	elif wd < -0.3:
		h += 0.09 * n * smoothstep(-0.3, -0.8, wd)
	if hl > 0.02 and site_id == 1:
		# a ravine for the tall cascade
		var q := _loc(x, z)
		var w := absf(q.x - 6.35 - q.y * 0.31)
		h = lerpf(h, minf(h, _ms * lerpf(3.2, -0.5, clampf((q.y - 3.6) / 3.0, 0.0, 1.0))), smoothstep(1.3, 0.6, w) * smoothstep(3.0, 3.4, q.y))
	elif hl > 0.02 and site_id == 0:
		# the stream has cut a notch into the hill; the cliff boulders sit in it
		var q := _loc(x, z)
		var s := (q.x + q.y) * 0.5
		var w := absf(q.x - q.y) * 0.7071
		var cut := _ms * lerpf(3.55, -0.5, clampf((s - 4.1) / 1.6, 0.0, 1.0))
		h = lerpf(h, minf(h, cut), smoothstep(1.35, 0.6, w) * smoothstep(3.0, 3.4, s))
	return h

## How high the rocks stand that are models on the ground: the granite of Kinabalu, the limestone of Langkawi and Niah (0: none).
func rock_h(x: float, z: float) -> float:
	match site_id:
		1:
			var q := _loc(x, z)
			return Props.granite_h(q.x, q.y) * _ms if q.x > 1.3 and q.x < 21.9 and q.y > 0.1 and q.y < 5.2 else 0.0
		5:
			var f := cliff_z(x)
			return 0.0 if z > f or cave_at(x, z) < 1.0 and z > f - K else maxf(cliff_roof(x, z), cliff_top(x) * smoothstep(0.1, 1.6 * K, z))
	var h := 0.0
	for r: Vector4 in rocks:
		h = maxf(h, r.w * smoothstep(r.z * 1.25, r.z * 0.6, Vector2(x - r.x, z - r.y).length()))
	return h

var rocks: Array[Vector4] = []   # the limestone hills of Langkawi: x, z, how wide, how high

func _jungle_w(x: float, z: float) -> float:
	return smoothstep(-0.4, 0.6, forest(x, z)) * (1.0 - _opened_w(x, z))

## How far the jungle has been cleared for good here: 1 in the middle of such land, fading out over half a tile.
func _opened_w(x: float, z: float) -> float:
	if _opened.is_empty():
		return 0.0
	var i := int(floor(x - 0.5))
	var j := int(floor(z - 0.5))
	var u := x - 0.5 - i
	var v := z - 0.5 - j
	var w := lerpf(lerpf(_ow(i, j), _ow(i + 1, j), u), lerpf(_ow(i, j + 1), _ow(i + 1, j + 1), u), v)
	return smoothstep(0.1, 0.75, w)

func _ow(i: int, j: int) -> float:
	return 1.0 if _opened.has(clampi(j, 0, N - 1) * N + clampi(i, 0, N - 1)) else 0.0

## Weights of (grass, sand, jungle floor) and the zone colour under them.
func _ground_zone(x: float, z: float, wd: float) -> Array:
	var n := _noise.get_noise_2d(x * 3.0, z * 3.0) * 0.5 + 0.5
	var n2 := _noise.get_noise_2d(x * 11.0 + 40.0, z * 11.0) * 0.5 + 0.5
	var c := (_pal["grass"][0] as Color).lerp(_pal["grass"][1], n).lerp(_pal["grass"][2], n2 * 0.3)
	var grass := 1.0
	var jungle := _jungle_w(x, z)
	c = c.lerp((_pal["floor"][0] as Color).lerp(_pal["floor"][1], n2), jungle * 0.92)
	# trodden earth fanning out from the bridge ends
	for p: Vector2 in _bridge_ends:
		var q := Vector2(x, z) - p
		var t := smoothstep(2.3, 0.3, Vector2(q.x * 0.72, q.y * 1.5).length() + (n2 - 0.5) * 1.1)
		if t > 0.0:
			c = c.lerp(_pal["trod"], t * 0.85)
			grass -= t * 0.8
	var sand_w: float = float(_s.get("beach", 2.4 * K)) - 2.4 * K
	var beach := smoothstep(SEA_Z - 3.1 * K - sand_w + n * 0.9, SEA_Z - 2.0 * K - sand_w, z if _shores.is_empty() else SEA_Z - shore(x, z))
	if _s.has("green"):
		beach = minf(beach, smoothstep(-0.9 + n * 0.9, 0.3, green(x, z)))
	c = c.lerp((_pal["sand"][0] as Color).lerp(_pal["sand"][1], n2), beach)
	if site_id == 4 and _on_bar(x, z):
		beach = smoothstep(-0.34, -0.04, wd)
		c = c.lerp(_pal["sand"][0], beach)
	# river banks: grass thins into earth
	var bank := smoothstep(0.62 + (n2 - 0.5) * 0.5, 0.08, wd) * (1.0 - beach)
	c = c.lerp(_pal["bank"], bank * 0.95)
	if wd < 0.0:
		var bed := (_pal["bed"][0] as Color).lerp(_pal["bed"][1], smoothstep(0.0, 1.2, -wd))
		c = c.lerp(bed, smoothstep(0.0, 0.35, -wd))
	var hl := hill(x, z)
	if site_id == 5 and z < cliff_z(x) + 1.2 * K:   # the floor of the caves: dry earth and guano, darker further in
		var inside := smoothstep(1.12, 0.9, cave_at(x, z)) * smoothstep(cliff_z(x) + 1.2 * K, cliff_z(x) - 0.2 * K, z)
		if inside > 0.0:
			c = c.lerp(Props._g("7a6a52").lerp(Props._g("4d4338"), smoothstep(cliff_z(x), cliff_z(x) - 2.6 * K, z)).lerp(Props._g("93866c"), n2 * 0.35), inside)
			grass *= 1.0 - inside
			jungle *= 1.0 - inside
	if hl > 0.05:
		var rockc := (_pal["rock"][0] as Color).lerp(_pal["rock"][1], n2).lerp(_pal["rock"][2], smoothstep(0.4, 0.7, n) * 0.8)
		var k := smoothstep(0.05, 0.6, hl)
		if site_id == 7 and not _on_knoll(x, z):   # tea: dark earth under the bushes, red paths up the steps, moss above
			var raw := tea_raw(x, z)
			var fr := raw / TEA_STEP - floorf(raw / TEA_STEP)
			rockc = Props._g("47703a").lerp(Props._g("5b8244"), n2).lerp(Props._g("96704a"), smoothstep(0.7, 0.8, fr) * 0.7)
			rockc = rockc.lerp(Props._g("3c6034").lerp(Props._g("55703c"), n2), smoothstep(TEA_TOP - 0.2, TEA_TOP + 0.3, raw))
		if site_id == 11:   # green mountains: moss and leaves nearly up to the top
			rockc = rockc.lightened(0.12).lerp(Props._g("4f7a3c").lerp(Props._g("6d9148"), n2), smoothstep(0.62, 0.3, n) * 0.8)
		c = c.lerp(rockc, k)
		grass -= k * 0.8
	if Gorge.on and Gorge.dist(x, z) < -0.3:
		c = Bengoh.wall(c, x, z, n, n2)
		grass *= smoothstep(-0.8, -0.3, Gorge.dist(x, z))
	grass = clampf(minf(grass, 1.0 - bank), 0.0, 1.0) * (1.0 - beach)
	return [c, grass, beach, jungle * (1.0 - beach)]

## The colour of a point of the ground as its mesh carries it: alpha 1 is ground (0 the cut side of the slab), and
## less than 1, down to 0.6, says how much of a sea beach it is, for the waves that run up the sand (ground.gdshader).
static func _shore_col(c: Color, x: float, z: float, wd: float) -> Color:
	if wd < 2.0 and wd > -1.2:
		c.a = 1.0 - 0.4 * sea_w(x, z, wd)
	return c

func _build_ground() -> void:
	var mat := _shader("res://shaders/ground.gdshader")
	_ground_mat = mat
	var step := 1.0 / RES
	# sample the height field once; normals come from its neighbours
	var gn := N * RES + 1
	var hs := PackedFloat32Array()
	hs.resize(gn * gn)
	for b in gn:
		for a in gn:
			hs[b * gn + a] = _look_h(a * step, b * step)
		if b % 16 == 15:
			await Loading.step("land")   # (see below)
	for cz in range(0, N, CHUNK):
		for cx in range(0, N, CHUNK):
			var v := PackedVector3Array()
			var nn := PackedVector3Array()
			var cc := PackedColorArray()
			var uv := PackedVector2Array()
			var uv2 := PackedVector2Array()
			var idx := PackedInt32Array()
			var cnt := CHUNK * RES + 1
			for b in cnt:
				for a in cnt:
					var ga := cx * RES + a
					var gb := cz * RES + b
					var x := ga * step
					var z := gb * step
					v.append(Vector3(x, hs[gb * gn + ga], z))
					var a0 := maxi(ga - 1, 0)
					var a1 := mini(ga + 1, gn - 1)
					var b0 := maxi(gb - 1, 0)
					var b1 := mini(gb + 1, gn - 1)
					nn.append(Vector3((hs[gb * gn + a0] - hs[gb * gn + a1]) / (a1 - a0), step, (hs[b0 * gn + ga] - hs[b1 * gn + ga]) / (b1 - b0)).normalized())
					var wd := water_dist(x, z)
					var zone := _ground_zone(x, z, wd)
					cc.append(_shore_col(zone[0], x, z, wd))
					uv.append(Vector2(zone[1], zone[2]))
					uv2.append(Vector2(wd, zone[3]))
			for b in cnt - 1:
				for a in cnt - 1:
					var i0 := b * cnt + a
					idx.append(i0); idx.append(i0 + 1); idx.append(i0 + cnt + 1)
					idx.append(i0); idx.append(i0 + cnt + 1); idx.append(i0 + cnt)
			# cut sides of the diorama block (the shader paints the soil strata)
			var edges: Array = []
			if cz == 0: edges.append([Vector3(cx, 0, 0), Vector3(1, 0, 0), Vector3(0, 0, -1)])
			if cz + CHUNK == N: edges.append([Vector3(cx, 0, N), Vector3(1, 0, 0), Vector3(0, 0, 1)])
			if cx == 0: edges.append([Vector3(0, 0, cz), Vector3(0, 0, 1), Vector3(-1, 0, 0)])
			if cx + CHUNK == N: edges.append([Vector3(N, 0, cz), Vector3(0, 0, 1), Vector3(1, 0, 0)])
			for e: Array in edges:
				var o: Vector3 = e[0]
				var dir: Vector3 = e[1]
				var out: Vector3 = e[2]
				for a in CHUNK * RES:
					var p0 := o + dir * (a * step)
					var p1 := o + dir * ((a + 1) * step)
					p0.y = _look_h(p0.x, p0.z)
					p1.y = _look_h(p1.x, p1.z)
					var i0 := v.size()
					v.append(p0); v.append(p1); v.append(Vector3(p1.x, Gorge.slab, p1.z)); v.append(Vector3(p0.x, Gorge.slab, p0.z))
					for k in 4:
						nn.append(out); cc.append(Color(0.3, 0.2, 0.1, 0.0)); uv.append(Vector2.ZERO); uv2.append(Vector2(9, 0))
					if dir.cross(Vector3.DOWN).dot(out) < 0.0:
						idx.append(i0); idx.append(i0 + 1); idx.append(i0 + 2); idx.append(i0); idx.append(i0 + 2); idx.append(i0 + 3)
					else:
						idx.append(i0); idx.append(i0 + 2); idx.append(i0 + 1); idx.append(i0); idx.append(i0 + 3); idx.append(i0 + 2)
			var mi := MeshInstance3D.new()
			mi.mesh = _array_mesh(v, nn, cc, uv, uv2, idx, mat)
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
			add_child(mi)
			_ground[Vector2i(cx, cz)] = [mi, v, nn, cc, uv, uv2, idx]
		await Loading.step("land")   # (a row of ground is laid: with a loading screen up, a picture is drawn; otherwise nothing waits)
	_join_ground()

## Paints the ground afresh round these tiles (keys): their jungle is gone for good, or back.
## Many at once (a save being loaded) repaint their whole pieces of ground; one or two only what lies round them.
func _repaint(keys: Array) -> void:
	if _ground.is_empty() or keys.is_empty():
		return
	if turf != null:
		turf.refresh(keys)
	var whole := keys.size() > 6
	var cnt := CHUNK * RES + 1
	var step := 1.0 / RES
	var todo := {}   # chunk -> [a0, b0, a1, b1] in the land's grid of ground points
	for key: int in keys:
		@warning_ignore("integer_division")
		var t := Vector2i(key % N, key / N)
		var box := [(t.x - 1) * RES, (t.y - 1) * RES, (t.x + 2) * RES, (t.y + 2) * RES]
		for cz in range(maxi(0, t.y - 1) / CHUNK * CHUNK, mini(N - 1, t.y + 1) + 1, CHUNK):
			for cx in range(maxi(0, t.x - 1) / CHUNK * CHUNK, mini(N - 1, t.x + 1) + 1, CHUNK):
				var c := Vector2i(cx, cz)
				if not todo.has(c):
					todo[c] = box.duplicate()
				else:
					var o: Array = todo[c]
					todo[c] = [mini(o[0], box[0]), mini(o[1], box[1]), maxi(o[2], box[2]), maxi(o[3], box[3])]
	for c: Vector2i in todo:
		var e: Array = _ground[c]
		var cc: PackedColorArray = e[3]
		var uv: PackedVector2Array = e[4]
		var uv2: PackedVector2Array = e[5]
		var o: Array = todo[c]
		var a0 := 0 if whole else clampi(int(o[0]) - c.x * RES, 0, cnt - 1)
		var a1 := cnt - 1 if whole else clampi(int(o[2]) - c.x * RES, 0, cnt - 1)
		var b0 := 0 if whole else clampi(int(o[1]) - c.y * RES, 0, cnt - 1)
		var b1 := cnt - 1 if whole else clampi(int(o[3]) - c.y * RES, 0, cnt - 1)
		for b in range(b0, b1 + 1):
			for a in range(a0, a1 + 1):
				var x := (c.x * RES + a) * step
				var z := (c.y * RES + b) * step
				var wd := water_dist(x, z)
				var zone := _ground_zone(x, z, wd)
				var k := b * cnt + a
				cc[k] = _shore_col(zone[0], x, z, wd)
				uv[k] = Vector2(zone[1], zone[2])
				uv2[k] = Vector2(wd, zone[3])
		e[3] = cc
		e[4] = uv
		e[5] = uv2
		(e[0] as MeshInstance3D).mesh = _array_mesh(e[1], e[2], cc, uv, uv2, e[6], _ground_mat)
		for w: Array in _wides:
			w[2] = w[2] or c in w[1]

# ---------- seen from far off ----------

## The ground lies in pieces of CHUNK tiles, so that close by little of it is drawn and no piece has too many lamps on it. From far off
## all of them are in the picture, and twice: sixty-four draws and sixty-four more for their shadows. So there are four wide pieces as
## well, made of the very same corners: beyond FAR they stand in for the others, and they always throw the shadow for them.
var _wides: Array = []       # [MeshInstance3D, its chunks, have they been painted afresh since?]
var _wide_at := 0.0

func _join_ground() -> void:
	@warning_ignore("integer_division")
	var half := ceili(N / CHUNK / 2.0) * CHUNK
	for cz in range(0, N, half):
		for cx in range(0, N, half):
			var own: Array = []
			for c: Vector2i in _ground:
				if c.x >= cx and c.x < cx + half and c.y >= cz and c.y < cz + half:
					own.append(c)
					(_ground[c][0] as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			var mi := MeshInstance3D.new()
			mi.mesh = _joined(own)
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
			add_child(mi)
			_wides.append([mi, own, false])

func _joined(own: Array) -> ArrayMesh:
	var all := SurfaceTool.new()
	all.begin(Mesh.PRIMITIVE_TRIANGLES)
	for c: Vector2i in own:
		all.append_from((_ground[c][0] as MeshInstance3D).mesh, 0, Transform3D.IDENTITY)
	all.set_material(_ground_mat)
	return all.commit()

## The view goes beyond FAR, or comes back.
func _wide_view() -> void:
	for w: Array in _wides:
		if _far and w[2]:
			w[0].mesh = _joined(w[1])
			w[2] = false
		w[0].cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if _far else GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
		for c: Vector2i in w[1]:
			(_ground[c][0] as MeshInstance3D).visible = not _far
	if outland != null:
		outland.seen_wide(_far)
	if sun != null:
		sun.shadow_caster_mask = 0xFFFFFFFF & ~SMALL if _far else 0xFFFFFFFF

## Some of the ground was painted afresh while it is seen from far off (trees felled, a field laid): a wide piece at a time.
func _mend_wide(dt: float) -> void:
	_wide_at -= dt
	if not _far or _wide_at > 0.0:
		return
	for w: Array in _wides:
		if w[2]:
			w[0].mesh = _joined(w[1])
			w[2] = false
			_wide_at = 0.25
			return

func _array_mesh(v: PackedVector3Array, nn: PackedVector3Array, cc: PackedColorArray, uv: PackedVector2Array, uv2: PackedVector2Array, idx: PackedInt32Array, mat: Material) -> ArrayMesh:
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_NORMAL] = nn
	arr[Mesh.ARRAY_COLOR] = cc
	arr[Mesh.ARRAY_TEX_UV] = uv
	arr[Mesh.ARRAY_TEX_UV2] = uv2
	arr[Mesh.ARRAY_INDEX] = idx
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	mesh.surface_set_material(0, mat)
	return mesh

func _build_water() -> void:
	var v := PackedVector3Array()
	var nn := PackedVector3Array()
	var cc := PackedColorArray()
	var uv := PackedVector2Array()
	var uv2 := PackedVector2Array()
	var idx := PackedInt32Array()
	var res := 3
	var cnt := N * res + 1
	var at := PackedInt32Array()   # vertex index per grid point, only where there is water nearby
	at.resize(cnt * cnt)
	at.fill(-1)
	var wd := PackedFloat32Array()
	wd.resize(cnt * cnt)
	for b in cnt:
		for a in cnt:
			wd[b * cnt + a] = water_dist(float(a) / res, float(b) / res)
	for b in cnt - 1:
		for a in cnt - 1:
			var g0 := b * cnt + a
			var quad := [g0, g0 + 1, g0 + cnt + 1, g0 + cnt]
			if minf(minf(wd[g0], wd[g0 + 1]), minf(wd[g0 + cnt], wd[g0 + cnt + 1])) > 0.0:
				continue
			for g: int in quad:
				if at[g] < 0:
					at[g] = v.size()
					var x := float(g % cnt) / res
					@warning_ignore("integer_division")
					var z := float(g / cnt) / res
					var e := water_point(x, z, wd[g])
					v.append(e[0])
					nn.append(Vector3.UP)
					cc.append(e[1])
					uv.append(e[2])
					uv2.append(e[3])
			idx.append(at[quad[0]]); idx.append(at[quad[1]]); idx.append(at[quad[2]])
			idx.append(at[quad[0]]); idx.append(at[quad[2]]); idx.append(at[quad[3]])
	water_mat = _shader("res://shaders/water.gdshader")
	_water = _water_mesh(_array_mesh(v, nn, cc, uv, uv2, idx, water_mat))
	_water_laid = [v, nn, cc, uv, uv2, idx]
	# glassy cut faces where the sea meets the block edge. Seen along the edge they drew a bright line on the open sea: they
	# are a mesh of their own and go with the stand, once the sea beyond is there
	v = PackedVector3Array()
	nn = PackedVector3Array()
	cc = PackedColorArray()
	uv = PackedVector2Array()
	uv2 = PackedVector2Array()
	idx = PackedInt32Array()
	for e: Array in [[Vector3(0, 0, N), Vector3(1, 0, 0), Vector3(0, 0, 1)], [Vector3(0, 0, 0), Vector3(0, 0, 1), Vector3(-1, 0, 0)], [Vector3(N, 0, 0), Vector3(0, 0, 1), Vector3(1, 0, 0)]]:
		var o: Vector3 = e[0]
		var dir: Vector3 = e[1]
		var out: Vector3 = e[2]
		for a in N * res:
			var p0 := o + dir * (float(a) / res)
			var p1 := o + dir * (float(a + 1) / res)
			var h0 := _look_h(p0.x, p0.z)
			var h1 := _look_h(p1.x, p1.z)
			if h0 > WATER_Y and h1 > WATER_Y:
				continue
			if Gorge.on and minf(Gorge.dist(p0.x, p0.z), Gorge.dist(p1.x, p1.z)) < 0.3:
				continue   # (a dry valley cut open, not water)
			var lift := out * 0.006
			var i0 := v.size()
			v.append(Vector3(p0.x, WATER_Y, p0.z) + lift); v.append(Vector3(p1.x, WATER_Y, p1.z) + lift)
			v.append(Vector3(p1.x, minf(h1, WATER_Y) - 0.02, p1.z) + lift); v.append(Vector3(p0.x, minf(h0, WATER_Y) - 0.02, p0.z) + lift)
			for k in 4:
				nn.append(out); cc.append(Color(1, 0, 0, 0)); uv.append(Vector2(-1.0, 1.0 if k < 2 else 0.0)); uv2.append(Vector2.ZERO)
			if dir.cross(Vector3.DOWN).dot(out) < 0.0:
				idx.append(i0); idx.append(i0 + 1); idx.append(i0 + 2); idx.append(i0); idx.append(i0 + 2); idx.append(i0 + 3)
			else:
				idx.append(i0); idx.append(i0 + 2); idx.append(i0 + 1); idx.append(i0); idx.append(i0 + 3); idx.append(i0 + 2)
	if not idx.is_empty():
		_cut = _water_mesh(_array_mesh(v, nn, cc, uv, uv2, idx, water_mat))

## A point of the water's face, as its mesh carries it: where, and for the shader (water.gdshader says what is what) colour, uv, uv2.
## On the map and beyond its edge.
func water_point(x: float, z: float, wd: float) -> Array:
	var flow := smoothstep(SEA_Z + 0.6, SEA_Z - 2.2, z if _shores.is_empty() else SEA_Z + 1.0)
	var pond := _on_pond(x, z)
	var mid := river_x(maxf(z, _s["z0"]) if not _riv.is_empty() else z)
	if not _brook.is_empty() and z < _brook[2] and absf(x - brook_x(z)) < absf(x - mid):
		mid = brook_x(z)
	return [Vector3(x, WATER_Y if not Gorge.on else WATER_Y - minf(1.6, Gorge.drop(x, z)), z),   # (it bends over the edge of a gorge)
		Color(clampf(-wd / 0.8 + 0.12, 0.0, 1.0), flow, _churn(x, z), 0.75 if pond else 1.0),
		Vector2(wd, 1.0 + (0.0 if pond else sea_w(x, z, wd))),   # y: 1 = surface, + how much it is open sea
		Vector2(_st_side, _st_along) if not _seg_near.is_empty() and stream_dist(x, z) < 1.2 else Vector2(x - mid, z)]   # (each arm runs its own way)

## The water beyond the edge (Outland) becomes one piece with this: the sea is drawn in one go, by one shader, and nothing can show where
## the map ends. `more` as _water_laid.
func widen_water(more: Array) -> void:
	if _water == null or _water_laid.is_empty():
		return
	var n := (_water_laid[0] as PackedVector3Array).size()
	var idx: PackedInt32Array = _water_laid[5]
	for k: int in more[5]:
		idx.append(n + k)
	for k in 5:
		_water_laid[k] += more[k]
	_water.mesh = _array_mesh(_water_laid[0], _water_laid[1], _water_laid[2], _water_laid[3], _water_laid[4], idx, water_mat)
	_water_laid = []

func _water_mesh(mesh: ArrayMesh) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	return mi

const RAPIDS := [14.4 * K, 21.4 * K, 25.0 * K]   # rows where the stream of Kinabalu tumbles over stones
## White water: below the falls and along the rapids.
func _churn(x: float, z: float) -> float:
	match site_id:
		0:
			return smoothstep(1.5, 0.1, _loc(x, z).distance_to(Vector2(6.25, 6.25)))
		1:
			var c := smoothstep(1.7, 0.2, _loc(x, z).distance_to(Vector2(8.45, 7.0)))
			for r: float in RAPIDS:   # steps where the stream tumbles over stones
				c = maxf(c, 0.62 * smoothstep(1.1, 0.2, absf(z - r)))
			return c * smoothstep(0.1, -0.5, water_dist(x, z))
		3:
			return 0.72 * smoothstep(0.0, 0.5, sin(z * 2.2) + 0.5) * smoothstep(4.4, 2.2, absf(z / K - 6.4)) * smoothstep(1.6, 0.7, absf(x - brook_x(z)) * 0.8 / K)
		4:
			return 0.75 * smoothstep(-0.2, 0.6, sin(z * 1.9 + x * 0.5) + 0.2) * smoothstep(9.6, 6.4, z / K) * smoothstep(-0.2, -0.9, water_dist(x, z))
		5:   # where the river wells up from under the rock
			return 0.6 * smoothstep(2.6 * K, 0.4 * K, Vector2(x - float(_pools[0][0]), z - float(_pools[0][1]) + 0.6 * K).length())
	return 0.0

# ---------- waterfall ----------

## A ribbon of falling water. Each path entry is [s, y, half width, foam]; off = sideways offset.
func _sheet(st: Dictionary, path: Array, off: float) -> void:
	var cols := 5
	var ln := _r01(off * 7.0 + 0.3) * 3.0
	var i0: int = (st["v"] as PackedVector3Array).size()
	for k in path.size():
		var e: Array = path[k]
		if k > 0:
			ln += Vector2(e[0], e[1]).distance_to(Vector2(path[k - 1][0], path[k - 1][1]))
		for c in cols:
			var u := float(c) / (cols - 1)
			var bulge := sin(u * PI) * 0.16 * float(e[2])   # rounder in the middle
			st["v"].append(_fall_pt(float(e[0]) + bulge, off + (u * 2.0 - 1.0) * float(e[2]), float(e[1]) + bulge * 0.4))
			st["n"].append(Vector3(0.6, 0.5, 0.6))
			st["c"].append(Color(e[3], _r01(off), 0.0, 0.25 if k == path.size() - 1 else 1.0))
			st["uv"].append(Vector2(u, ln))
			st["uv2"].append(Vector2.ZERO)
	for k in path.size() - 1:
		for c in cols - 1:
			var a := i0 + k * cols + c
			for q: int in [a, a + 1, a + cols + 1, a, a + cols + 1, a + cols]:
				st["i"].append(q)

static func _r01(x: float) -> float:
	return fposmod(sin(x * 12.9898) * 43758.5453, 1.0)

func _foam_disc(x: float, z: float, size: Vector2, mode: int, y := WATER_Y + 0.02) -> void:
	var m := _shader("res://shaders/fall.gdshader")
	m.set_shader_parameter("mode", mode)
	if mode == 2:
		m.set_shader_parameter("splash", sea_w(x, z, water_dist(x, z)))
	m.render_priority = 1
	var q := PlaneMesh.new()
	q.size = size
	q.material = m
	var mi := MeshInstance3D.new()
	mi.mesh = q
	mi.position = Vector3(x, y, z)
	mi.rotation.y = -PI * 0.25
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)

func _build_fall() -> void:
	var st := {"v": PackedVector3Array(), "n": PackedVector3Array(), "c": PackedColorArray(), "uv": PackedVector2Array(), "uv2": PackedVector2Array(), "i": PackedInt32Array()}
	if site_id == 1:
		_fall_kinabalu(st)
		return
	# one stream leaping from ledge to ledge: s, y, half width, foam
	_sheet(st, [[2.9, 4.03, 0.2, 0.0], [3.5, 3.98, 0.24, 0.0], [4.1, 3.93, 0.27, 0.0], [4.4, 3.85, 0.29, 0.05], [4.6, 3.6, 0.31, 0.1], [4.72, 3.2, 0.33, 0.25],
		[4.8, 2.75, 0.37, 0.6], [4.9, 2.48, 0.46, 1.0], [5.06, 2.42, 0.5, 0.7], [5.24, 2.34, 0.5, 0.15], [5.38, 2.05, 0.48, 0.1], [5.45, 1.7, 0.48, 0.4],
		[5.5, 1.42, 0.54, 1.0], [5.64, 1.32, 0.6, 0.8], [5.82, 1.24, 0.62, 0.2], [5.96, 0.95, 0.6, 0.1], [6.04, 0.5, 0.62, 0.35], [6.1, 0.1, 0.68, 0.9], [6.18, -0.1, 0.74, 1.0]], 0.0)
	_fall_mesh(st)
	var at := _out(6.32, 6.32)
	_foam_disc(at.x, at.y, Vector2(2.1, 1.35) * _ms, 1)
	# spray at each landing
	for e: Array in [[_fall_pt(6.2, 0.0, 0.1), 14, 0.42, 1.0], [_fall_pt(5.6, 0.0, 1.45), 6, 0.3, 0.6], [_fall_pt(5.0, 0.0, 2.6), 6, 0.25, 0.6]]:
		_spray(e[0], e[1], e[2], e[3])

func _fall_mesh(st: Dictionary) -> void:
	var mat := _shader("res://shaders/fall.gdshader")
	mat.render_priority = 2
	var mi := MeshInstance3D.new()
	mi.mesh = _array_mesh(st["v"], st["n"], st["c"], st["uv"], st["uv2"], st["i"], mat)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_mark.add_child(mi)

func _spray(at: Vector3, amount: int, radius: float, size: float) -> void:
	var p := CPUParticles3D.new()
	p.position = at
	p.amount = amount
	p.lifetime = 2.2
	p.preprocess = 2.2   # without it the unborn particles show as a dark smudge for the first seconds
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = radius
	p.direction = Vector3.UP
	p.spread = 40.0
	p.gravity = Vector3(0, 0.05, 0)
	p.initial_velocity_min = 0.15
	p.initial_velocity_max = 0.4
	p.scale_amount_min = 0.7 * size
	p.scale_amount_max = 1.5 * size
	var qm := QuadMesh.new()
	var sm := StandardMaterial3D.new()
	sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	sm.albedo_texture = soft_tex
	sm.albedo_color = Color(0.9, 0.97, 1.0, 0.24)
	sm.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	sm.vertex_color_use_as_albedo = true
	sm.render_priority = 3
	qm.material = sm
	p.mesh = qm
	var gr := Gradient.new()
	gr.set_color(0, Color(1, 1, 1, 0.0))
	gr.add_point(0.25, Color(1, 1, 1, 1))
	gr.set_color(gr.get_point_count() - 1, Color(1, 1, 1, 0))
	p.color_ramp = gr
	_mark.add_child(p)

## Boulders stacked into a stepped cliff around the cascade, with ferns and creepers spilling over the ledges.
func _build_cliff() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 41
	var b := MB.new()
	var stone := Props._g("a89c86")
	var wet := Props._g("767168")
	var put := func(s: float, w: float, top: float, rad: Vector3, col: Color, moss: float, seg := 8) -> void:
		var p := _fall_pt(s, w, 0.0)
		b.at(p.x, 0, p.z, PI * 0.25)   # local x runs across the fall, z towards the viewer
		Props._boulder(b, 0, top - rad.y, 0, rad, col, rng, moss, seg)
	if site_id == 1:
		_cliff_kinabalu(b, rng, wet)
		_mark.add_child(b.instance())
		return
	# the three walls behind the water and the ledges between them
	for e: Array in [[4.2, 3.86, 1.9, 0.5], [4.75, 2.38, 1.5, 0.52], [5.38, 1.24, 1.6, 0.5]]:
		put.call(e[0], 0.0, e[1], Vector3(0.62, e[2], e[3]), wet, 0.0)
	# shoulders stepping down either side
	for side: float in [-1.0, 1.0]:
		for e: Array in [
				[3.75, 0.85, 4.35, 0.62, 1.3], [4.3, 1.0, 4.05, 0.55, 2.2], [4.72, 0.92, 3.2, 0.46, 1.9], [4.95, 1.25, 2.75, 0.5, 2.0],
				[5.2, 0.9, 2.05, 0.36, 1.6], [5.5, 1.35, 1.7, 0.5, 1.8], [5.72, 0.98, 1.12, 0.36, 1.4], [5.95, 1.45, 0.75, 0.42, 1.0], [6.05, 1.02, 0.34, 0.28, 0.7],
				[4.6, 1.75, 3.0, 0.62, 2.4], [5.1, 2.05, 1.95, 0.55, 1.9]]:
			var near := smoothstep(1.35, 0.85, e[1])
			put.call(e[0] + rng.randf_range(-0.07, 0.07), side * (e[1] + rng.randf_range(-0.08, 0.1)), e[2] + rng.randf_range(-0.16, 0.16), Vector3(e[3] * rng.randf_range(0.9, 1.15), e[4], e[3]), stone.lerp(wet, near * 0.75), 0.85)
	# rocks in the plunge pool
	for e: Array in [[6.35, -0.86, 0.1, 0.2], [6.55, 1.02, 0.06, 0.24], [6.25, 0.72, 0.04, 0.15]]:
		put.call(e[0], e[1], e[2], Vector3(e[3] * 1.2, 0.4, e[3]), wet, 0.35, 7)
	# crags round the rest of the hill
	for k in 34:
		var a := lerpf(-1.05, 2.62, (k + rng.randf()) / 34.0)
		var r: float = [2.35, 3.0, 3.5][k % 3] + rng.randf_range(-0.2, 0.2)
		var x := 2.4 + cos(a) * r
		var z := 2.4 + sin(a) * r
		if x < 0.5 or z < 0.5 or absf(x - z) * 0.7071 < 2.2:
			continue
		var s := rng.randf_range(0.34, 0.62)
		b.at(x, 0, z, rng.randf() * TAU)
		Props._boulder(b, 0, _lh(x, z) - s * 0.9, 0, Vector3(s * 1.1, s * rng.randf_range(1.4, 2.2), s), stone.darkened(rng.randf() * 0.15), rng, 0.85)
	# creepers hanging over the lips of the ledges
	b.reset()
	b.sway = 0.5
	for e: Array in [[4.72, -0.72, 3.95, 1.0], [4.72, 0.78, 3.95, 1.15], [5.42, -1.0, 2.55, 0.9], [5.4, 0.92, 2.35, 0.75], [5.16, 1.6, 3.0, 1.0], [5.2, -1.75, 2.95, 1.0], [5.95, -1.4, 1.6, 0.7], [5.98, 1.45, 1.55, 0.7]]:
		for k in 7:
			var p := _fall_pt(e[0] + rng.randf_range(-0.06, 0.08), e[1] + rng.randf_range(-0.26, 0.26), e[2] + rng.randf_range(-0.08, 0.05))
			var ln: float = float(e[3]) * rng.randf_range(0.45, 1.0)
			var acc := Vector3(0.7071, 0, -0.7071)
			Props._leaf(b, p, p + Vector3(0.05, -ln, 0.05), acc * 0.03, Vector3(0.5, 0.6, 0.5), Props._g("7fa844"), Props._g("4f7a30"), 0.25)
			for q in 3:
				var o := p + Vector3(0.03, -ln * (0.2 + 0.27 * q), 0.03)
				Props._leaf(b, o, o + acc * (0.1 if (q + k) % 2 else -0.1) + Vector3(0.05, -0.08, 0.05), Vector3(0.02, 0.035, 0.02), Vector3(0.5, 0.7, 0.5), Props._g("5d8a36"), Props._g("a3c456"), 0.5)
	b.reset()
	for e: Array in [[4.5, -1.15, 3.95, 0.9], [4.55, 1.2, 3.9, 1.0], [5.05, 1.05, 2.75, 0.7], [5.3, -1.25, 2.35, 0.8], [5.72, 1.4, 1.55, 0.8], [5.95, -1.6, 0.75, 0.8], [6.2, 1.5, 0.35, 0.8], [6.2, -1.28, 0.2, 0.7]]:
		var p := _fall_pt(e[0], e[1], e[2])
		b.at(p.x, p.y, p.z, rng.randf() * TAU, e[3])
		Props.fern(b, rng)
	b.reset()
	_mark.add_child(b.instance())

## height() in the landmark's own frame.
func _lh(x: float, z: float) -> float:
	var p := _out(x, z)
	return height(p.x, p.y) / _ms

# ---------- boat lanes ----------

var _lane_marks: MeshInstance3D

## The lanes between the boat landings (Game._lay_ferry), staked out with bamboo poles and pennants along one side.
func mark_ferry() -> void:
	if _lane_marks != null:
		_lane_marks.queue_free()
		_lane_marks = null
	if ferry.is_empty():
		return
	var b := MB.new()
	var cane := Props._g("c9b168")
	for t: Vector2i in ferry:
		if ferry[t] != 1 or (t.x * 7 + t.y * 13) % 3 != 0:
			continue
		for d: Vector2 in [Vector2(0.42, 0.42), Vector2(-0.42, -0.42), Vector2(0.42, -0.42), Vector2(-0.42, 0.42)]:   # off the middle of the lane
			var p := Vector2(t.x + 0.5, t.y + 0.5) + d
			var c := Vector2i(int(floor(p.x + d.x * 0.3)), int(floor(p.y + d.y * 0.3)))
			if ferry.has(c) or water_dist(p.x, p.y) > -0.25:
				continue
			var lean := 0.03 * sin(t.x * 1.7 + t.y * 2.3)
			b.tube(PackedVector3Array([Vector3(p.x, WATER_Y - 0.3, p.y), Vector3(p.x + lean, 0.3, p.y - lean)]), 0.014, cane, MB.BAMBOO, 5)
			b.box(0.012, 0.07, 0.13, p.x + lean, 0.26, p.y - lean + 0.07, [Color(0.86, 0.2, 0.16), Color(0.95, 0.8, 0.25), Color(0.9, 0.9, 0.86)][(t.x + t.y) % 3], MB.COL)
			break
	_lane_marks = b.instance()
	add_child(_lane_marks)

# ---------- bridges ----------

## Timber bridges: cross planks on two beams, posts with caps, handrails, X braces, lanterns.
## The upper one carries a small thatched shelter (wakaf).
func _build_bridges() -> void:
	if Gorge.on:   # over a gorge they are of bamboo and hang
		Gorge.build(self)
		return
	var wood := Props._g("a98256")
	var dark := Props._g("6e4f34")
	for row in (_s["bridges"] as Array).size():
		var span: Array = _s["bridges"][row]
		var j: int = span[0]
		var b := MB.new()
		var rng := RandomNumberGenerator.new()
		rng.seed = 60 + j
		var i0 := N
		var i1 := 0
		for i in range(span[1], span[2]):
			if bridge.has(Vector2i(i, j)):
				i0 = mini(i0, i)
				i1 = maxi(i1, i)
		var x0 := i0 - 0.45
		var x1 := i1 + 1.45
		var z := j + 0.5
		var ln := x1 - x0
		_decks.append([x0, x1, z])
		# deck height: a short ramp at each end, a slight arch between
		var deck := func(x: float) -> float:
			var e := minf(x - x0, x1 - x)
			return 0.015 + 0.09 * smoothstep(0.0, 0.5, e) + 0.03 * sin(clampf((x - x0) / ln, 0.0, 1.0) * PI)
		var n := int(round(ln / 0.135))
		for k in n:
			var x := x0 + ln * (k + 0.5) / n
			var tilt := atan2(deck.call(x + 0.06) - deck.call(x - 0.06), 0.12)
			var from := b.mark()
			b.box(ln / n * 0.9, 0.035, 0.82 + rng.randf_range(0.0, 0.05), x, deck.call(x) - 0.018, z + rng.randf_range(-0.012, 0.012), wood.darkened(rng.randf_range(0.0, 0.25)), MB.WOOD, Vector3(0, 0, tilt), 0.3)
			b.pattern(from, 1.0, true)   # the grain runs along the plank
		var np := maxi(5, int(round(ln / 0.95)))
		for s: float in [-0.4, 0.4]:
			var beam := PackedVector3Array()
			var rail := PackedVector3Array()
			for k in np:
				var x := x0 + 0.06 + (ln - 0.12) * k / (np - 1)
				var y: float = deck.call(x)
				beam.append(Vector3(x, y - 0.06, z + s * 0.86))
				rail.append(Vector3(x, y + 0.31, z + s))
				b.box(0.05, 0.4, 0.05, x, y - 0.04, z + s, dark, MB.WOOD)
				b.hip(0.085, 0.04, 0.085, x, y + 0.36, z + s, dark.lightened(0.15), 0.0, false, MB.WOOD)
			b.tube(beam, 0.04, dark, MB.WOOD, 4, -1.0, 0.3)
			b.tube(rail, 0.02, wood.lightened(0.08), MB.WOOD, 4, -1.0, 0.3)
			for k in np - 1:
				var p0 := rail[k]
				var p1 := rail[k + 1]
				b.tube(PackedVector3Array([p0 + Vector3(0, -0.04, 0), p1 + Vector3(0, -0.27, 0)]), 0.011, wood, MB.WOOD, 3, -1.0, 0.3, false)
				b.tube(PackedVector3Array([p0 + Vector3(0, -0.27, 0), p1 + Vector3(0, -0.04, 0)]), 0.011, wood, MB.WOOD, 3, -1.0, 0.3, false)
			# piles standing in the river
			for px: float in [x0 + ln * 0.3, x0 + ln * 0.7]:
				b.cyl(0.042, 0.055, 0.78, px, -0.65, z + s * 0.92, dark.darkened(0.15), MB.WOOD, 6)
			# lanterns on the end posts
			for px: float in [x0 + 0.06, x1 - 0.06]:
				if (s > 0.0) == (px > x0 + 1.0):
					_bridge_lantern(b, px, deck.call(px) + 0.38, z + s, dark)
		for px: float in [x0 + ln * 0.3, x0 + ln * 0.7]:
			b.box(0.05, 0.05, 0.86, px, -0.02, z, dark, MB.WOOD)
		if row == 0:
			# little thatched shelter over the middle of the span
			var cx := (x0 + x1) * 0.5
			for sx: float in [-0.42, 0.42]:
				for s: float in [-0.4, 0.4]:
					b.cyl(0.022, 0.028, 0.95, cx + sx, 0.08, z + s, dark, MB.WOOD, 5)
				b.box(0.035, 0.04, 0.9, cx + sx, 0.98, z, dark, MB.WOOD)
			for s: float in [-0.4, 0.4]:
				b.box(0.95, 0.04, 0.035, cx, 0.98, z + s, dark, MB.WOOD)
			b.roof(1.24, 0.4, 1.16, cx, 0.99, z, MB.C("a08a5a"), false, 0.4, 0.12, 0.05, 0.045)
			b.box(1.1, 0.03, 0.05, cx, 1.375, z, dark, MB.WOOD)
			for sx: float in [-0.62, 0.62]:   # crossed finials (silang gunting)
				for s: float in [-1.0, 1.0]:
					b.box(0.025, 0.24, 0.03, cx + sx, 1.45, z, dark, MB.WOOD, Vector3(s * 0.5, 0, 0))
			_bridge_lantern(b, cx + 0.42, 0.72, z + 0.46, dark)
		add_child(b.instance())

func _bridge_lantern(b: MB, x: float, y: float, z: float, frame: Color) -> void:
	bridge_lamps.append(Vector3(x, y + 0.08, z))
	b.box(0.13, 0.02, 0.13, x, y, z, frame, MB.WOOD)
	b.cyl(0.07, 0.05, 0.13, x, y + 0.02, z, MB.C("ffbe5c"), MB.GLOW, 6, Vector3.ZERO, 0.0)
	b.hip(0.2, 0.08, 0.2, x, y + 0.15, z, frame, 0.0, false, MB.WOOD)

# ---------- plants ----------

func _multi(mesh: Mesh, xforms: Array, shadows := true, tints: Array = [], parent: Node3D = null) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = not tints.is_empty()
	mm.mesh = mesh
	mm.instance_count = xforms.size()
	for k in xforms.size():
		mm.set_instance_transform(k, xforms[k])
		if not tints.is_empty():
			mm.set_instance_color(k, tints[k])
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadows else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	(parent if parent else self as Node3D).add_child(mi)
	return mi

## Kinds of scattered plant: how many different meshes to grow, whether they cast shadows, and 1 for the tall ones.
const KINDS := {
	"rain": [3, true, 1], "rain2": [2, true, 1], "tall": [2, true, 1], "palm": [2, true, 1], "banana": [2, true, 1], "bamboo": [2, true, 1],
	"nipah": [1, true], "fern": [2, false], "bush": [2, true], "flower": [3, true], "pandan": [1, false], "rock": [3, true],
	"reeds": [2, false], "lotus": [2, false], "shells": [1, false], "driftwood": [1, true], "wild": [3, false], "tuft": [3, false],
	"canopy": [3, true, 1], "pitcher": [2, false], "mangrove": [2, true], "paddy": [1, false],
	"clump": [2, false], "pebbles": [2, false], "frond": [1, false], "tea": [2, true],
	"vine": [2, false], "husk": [2, false],   # a sea beach (last, so that the kinds before them grow as they always did)
}

const LITTER := ["pebbles", "frond", "clump", "wild", "shells"]   # too small to see from far off: hidden beyond LITTER_FAR
const FAR := 27.0          # zoom from which the woods wear their lighter meshes, grown from fewer and larger leaves
const LITTER_FAR := 33.0   # zoom (tiles across the short side of the screen)

## The render layer of what is too small for its shadow to be made out from far off: what people carry, hens, door posts. Every camera and every
## light sees it like the others; only the sun's shadow passes over it beyond FAR (_wide_view).
const SMALL := 1 << 14

const COLD := [1, 7, 11]   # the mossy forest of the heights: Kinabalu, Cameron, Bengoh

func _grow(kname: String, variant: int, b: MB, rng: RandomNumberGenerator) -> void:
	if Crowns.has(kname) and not Bodies.on:   # (below is what the game takes them for, see Bodies)
		Crowns.tree(b, kname, variant, rng, site_id in COLD)
		return
	match kname:
		"rain": Props.rain_tree(b, rng, 2.7 + variant * 0.35, [0.0, -0.02, 0.025][variant])
		"rain2": Props.rain_tree(b, rng, 2.0 + variant * 0.3, [-0.045, 0.02][variant])
		"tall": Props.tall_tree(b, rng, 4.5 + variant * 0.7)
		"palm": Props.coconut_palm(b, rng, 2.6 + variant * 0.6)
		"banana": Props.banana(b, rng)
		"bamboo": Props.bamboo(b, rng)
		"nipah": Props.nipah(b, rng)
		"fern": Props.fern(b, rng)
		"bush": Props.bush(b, rng)
		"flower": Props.bush(b, rng, [Props._g("ea4335"), Props._g("f7cf3c"), Props._g("f58fb4")][variant])
		"pandan": Props.pandan(b, rng)
		"rock": Props.rock(b, rng, 0.2 + variant * 0.07)
		"reeds": Props.reeds(b, rng)
		"lotus": Props.lotus(b, rng)
		"shells": Props.shells(b, rng)
		"driftwood": Props.driftwood(b, rng)
		"wild": Props.wildflower(b, rng, [Props._g("fff6e0"), Props._g("f9d34a"), Props._g("e79ad0")][variant])
		"tuft": Props.grass_tuft(b, rng)
		"canopy": Props.canopy(b, rng, 2.5 + variant * 0.55, [0.0, 0.03, -0.03][variant])
		"pitcher": Props.pitcher(b, rng)
		"mangrove": Props.mangrove(b, rng)
		"tea": Props.tea(b, rng)
		"paddy": Props.paddy_tuft(b, rng)
		"clump":   # a waist-high clump of lalang
			b.sway = 0.85
			var own := Green._own(rng)
			var low := Props._g("5a7a30")
			Green.cushion(b, Vector3.ZERO, 0.1, 0.3, 46, 0.009, low, Props._g("a4bb56"), own, 0.6)
			for i in 3:
				var a := TAU * i / 3.0 + rng.randf_range(-0.5, 0.5)
				Green.cushion(b, Vector3(cos(a), 0, sin(a)) * 0.13, 0.07, 0.15, 16, 0.0085, low, Props._g("9cb04c"), own, 0.9)
			if Props.lean == 1:
				for i in 4:   # silky seed heads above the blades
					var a := i * 2.4 + rng.randf_range(-0.3, 0.3)
					var d := Vector3(cos(a), 0, sin(a))
					Green.plume(b, d * 0.03, d * rng.randf_range(0.07, 0.15) + Vector3.UP * rng.randf_range(0.31, 0.4), Props._g("c9bd84"), Props._g("fff0cd"))
			b.sway = 0.0
		"vine":   # tapak kuda, the beach morning glory: runners over the sand, round leaves in pairs, a few pink trumpets
			b.sway = 0.12
			for i in 4 + variant:
				var a := TAU * i / (4.0 + variant) + rng.randf_range(-0.4, 0.4)
				var d := Vector3(cos(a), 0, sin(a))
				var side := Vector3(-d.z, 0, d.x)
				var far := rng.randf_range(0.26, 0.46)
				var bend := rng.randf_range(-0.12, 0.12)
				var pts := PackedVector3Array()
				for q in 4:
					pts.append(d * (far * q / 3.0) + side * (bend * sin(q * 1.3)) + Vector3.UP * 0.012)
				b.tube(pts, 0.006, Props._g("7a8a4a"), MB.COL, 3, 0.004, 0.2)
				for q in 5:
					var at := pts[1 + (q >> 1)].lerp(pts[mini(2 + (q >> 1), 3)], 0.5 * (q % 2)) + Vector3.UP * 0.02
					for sg: float in [-1.0, 1.0]:
						var tip := at + side * sg * 0.075 + d * 0.02 + Vector3.UP * 0.03
						Props._leaf(b, at, tip, d * 0.036, (Vector3.UP + side * sg * 0.5).normalized(), Props._g("3f7a3a"), Props._vary(Props._g("79b04e"), rng), 0.6)
				if i % 2 == 0:
					var at := pts[2] + Vector3.UP * 0.05
					Props.stem(b, pts[2], at, 0.003)
					Props._flower(b, at, (Vector3.UP + d * 0.5).normalized(), 0.05, Props._g("e58fc6") if variant == 0 else Props._g("c98be0"))
			b.sway = 0.0
		"husk":   # what the tide and the palms leave: coconut husks split open, an old nut, a grey palm stalk
			for i in 2 + variant:
				var a := rng.randf_range(0.0, TAU)
				var p := Vector3(cos(a), 0, sin(a)) * rng.randf_range(0.05, 0.22)
				b.sph(0.062, p.x, 0.03, p.z, Props._g("8a6a44").lerp(Props._g("6b5136"), rng.randf()), MB.HAIR, Vector3(1.25, 0.62, 0.9), 6, 4, 0.3, i + 3, 0.4)
				b.sph(0.034, p.x + 0.015, 0.05, p.z, Props._g("c9ad7c"), MB.HAIR, Vector3(1.2, 0.5, 0.85), 5, 3)   # the pale fibre inside
			b.tube(PackedVector3Array([Vector3(-0.3, 0.015, 0.12), Vector3(-0.05, 0.03, 0.2), Vector3(0.24, 0.02, 0.24)]), 0.02, Props._g("9c9080"), MB.BARK, 4, 0.008, 0.3)
		"pebbles":
			for i in 5:
				var s := rng.randf_range(0.018, 0.05)
				Props._boulder(b, rng.randf_range(-0.16, 0.16), -s * 0.4, rng.randf_range(-0.16, 0.16), Vector3(s, s * 0.8, s * 0.85), Props._g("9a8f7c").lerp(Props._g("73695a"), rng.randf()), rng, 0.2, 5)
		"frond":   # a palm frond that came down in the wind
			var p0 := Vector3(-0.28, 0.02, 0)
			for i in 9:
				var x := -0.2 + i * 0.055
				for sg: float in [-1.0, 1.0]:
					Props._leaf(b, Vector3(x, 0.022, 0), Vector3(x + 0.09, 0.012, sg * (0.15 - absf(i - 4) * 0.022)), Vector3(0.012, 0, 0), Vector3.UP, Props._g("8a7340"), Props._g("b39a5c"), 0.3)
			b.cyl(0.006, 0.01, 0.56, p0.x, p0.y, 0, Props._g("8d7447"), MB.BARK, 3, Vector3(0, 0, -PI * 0.5))

## First entry of a [cumulative chance, kind] table that covers r ("" when none does).
static func _pick(table: Array, r: float) -> String:
	for e: Array in table:
		if r < e[0]:
			return e[1]
	return ""

## 0 = plant freely, 1 = keep it low, 2 = keep clear: views to the falls, room for the landmarks.
static func _open_view(x: float, z: float) -> int:
	match site_id:
		0:
			var q := _loc(x, z)
			if q.x + q.y > 3.0 and q.x + q.y < 17.5 and absf(q.x - q.y) < 3.0:
				return 2 if absf(q.x - q.y) < 2.2 else 1
		1:
			var q := _loc(x, z)
			var w := q.x - 6.35 - q.y * 0.31
			if q.y > 2.0 and q.y < 10.5 and w > -1.6 and w < 3.2 + (q.y - 4.0) * 0.45:
				return 2 if w < 2.4 else 1
			if q.x > 21.4 and q.x < 33.2 and q.y < 9.0:
				return 2 if q.y < 7.0 else 1   # the terraces stay in sight
		3:
			for g: Vector3 in GIANTS:
				var q := Vector2(x - g.x, z - g.y)
				if q.length() < 1.5:
					return 2
				if absf(q.x - q.y) < 1.8 and q.x + q.y > 0.0 and q.x + q.y < 3.4:
					return 1
		4:
			if Vector2(x - BELIAN.x, z - BELIAN.y).length() < 1.5:
				return 2
		5:   # the mouths of the caves stay in sight, and nothing tall stands before the great one
			for m: Array in MOUTHS:
				var off: float = absf(x - m[0]) - m[1]
				if z < m[4] + 1.6 * K and off < 0.6 * K:
					return 2
				if z < m[4] + 4.2 * K and off < 1.2 * K and m[1] > 3.0 * K:
					return 1
		11:
			return Bengoh.view(x, z)
	return 0

## Small details disappear sooner than tree crowns, especially at Saver resolution.
const UNDERGROWTH := ["tuft", "clump", "reeds", "paddy", "wild", "bush", "flower", "lotus"]
const MOWN := ["tuft", "clump", "reeds", "wild", "bush", "flower", "fern", "pitcher", "pandan", "rock"]   # what would come through a mat, or stand where somebody of a feast is to stand
const BLADES := ["tuft", "clump", "wild", "reeds"]   # the Saver draws fewer dots: these have few and broad blades sooner there
var _small_far := false
var _broad := false

## Plants with enough leaves for the lighter mesh to matter.
static func heavy_kind(kname: String) -> bool:
	return KINDS[kname].size() > 2 or kname in UNDERGROWTH or kname in ["fern", "mangrove", "nipah", "tea"]

## Kinds that are drawn from more and smaller leaves when the view is close (Green.level 2).
const SOFT := ["rain", "rain2", "tall", "canopy", "mangrove", "fern", "bush", "flower", "reeds", "wild", "tuft", "clump", "tea", "palm"]
const NEAR := 10.0         # zoom from which they are, coming closer (Saver: only at arm's length)
var _woods := {}          # MultiMesh -> [full mesh, mesh for the far view or null, has a window in it, mesh for the close view or null]
var _names := {}          # MultiMesh -> kind of plant (for --weigh)
var _far := false
var _near := false
var _see := {}         # mesh -> its copy in the materials that let a whole tree go (SeeThrough)

func _dress(mm: MultiMesh) -> void:
	var e: Array = _woods[mm]
	var simple: bool = _far or (_small_far and _names[mm] in UNDERGROWTH) or (_broad and _names[mm] in BLADES)
	var m: ArrayMesh = e[1] if simple and e[1] != null else (e[3] if _near and e[3] != null and _plants.is_seen(mm) else e[0])
	if e[2]:
		m = see_mesh(m, foot_of(e[0]))
	if mm.mesh != m:
		mm.mesh = m

## Out of somebody's own eyes the plants right before them wear their many small leaves and those far off next to none, in one and the same
## picture: so every kind has two more forms of itself then (PlantBatches.forms). Made the first time, kept for the next.
func eye_woods() -> void:
	if _plants.has_forms():
		return
	for mm: MultiMesh in _woods.keys():
		var e: Array = _woods[mm]
		var mi: Array = [null, null]
		for k in 2:
			var mesh: ArrayMesh = e[3] if k == 0 else e[1]
			if mesh == null or (k == 0 and Prefs.low):
				continue
			var twin := MultiMesh.new()
			twin.transform_format = MultiMesh.TRANSFORM_3D
			twin.use_colors = mm.use_colors
			twin.mesh = mesh
			twin.instance_count = mm.instance_count
			var at := MultiMeshInstance3D.new()
			at.multimesh = twin
			at.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if KINDS[_names[mm]][1] else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(at)
			mi[k] = twin
		_plants.forms(mm, mi[0], mi[1], _names[mm] in UNDERGROWTH or _names[mm] in LITTER)
	_plants.again = true

var _high := {}        # MultiMesh -> how tall that plant is for the game, however it is drawn (Bodies)

## How tall a plant is, whichever of its forms is seen: the time a tree takes to fall hangs on it.
func high(mm: MultiMesh) -> float:
	return _high[mm]

## What the shaders are told of a plant that may step aside (see_crown).
static func crown_of(m: ArrayMesh) -> Vector4:
	var box := m.get_aabb()
	var low := box.end.y * 0.4
	for k in m.get_surface_count():   # where its leaves begin
		if m.surface_get_material(k) in [MB.mat_leaf, MB.mat_crown]:
			low = maxf(low, (RenderingServer.mesh_get_surface(m.get_rid(), k).get("aabb", AABB()) as AABB).position.y)
	return Vector4(maxf(box.size.x, box.size.z) * 0.42, low, box.end.y, 1.0)

## ...and how thick its foot is (see_trunk), in whichever of its forms.
func foot_of(full: Mesh) -> float:
	return float(_girth[full][2]) if _girth.has(full) else 0.0

func see_mesh(m: ArrayMesh, foot := 0.0) -> ArrayMesh:
	if not _see.has(m):
		var c: ArrayMesh = m.duplicate()
		var crown := crown_of(m)
		for k in c.get_surface_count():
			var mat := MB.see_of(c.surface_get_material(k))
			mat.set_shader_parameter("see_crown", crown)
			mat.set_shader_parameter("see_trunk", foot)
			look.bind(mat)
			c.surface_set_material(k, mat)
		_see[m] = c
	return _see[m]

## The kinds of plants of which one stands in the way of somebody (SeeThrough); all others are drawn plainly again.
func open_woods(want: Dictionary) -> void:
	for mm: MultiMesh in _woods:
		if _woods[mm][2] != want.has(mm):
			_woods[mm][2] = want.has(mm)
			_dress(mm)

# After the camera and sun have both moved, including a jump to another villager.
func _cull_plants() -> void:
	if is_inside_tree():
		var cam := get_viewport().get_camera_3d()
		if Eyes.on:   # (in the very first picture as well, which comes before the next _process: before they are sorted into near and far)
			eye_woods()
		_plants.update(cam, sun, Gorge.slab - 0.6)
		if _plants.changed:   # (only a kind that is in the picture is worth its many small leaves)
			_plants.changed = false
			if _near:
				for mm: MultiMesh in _woods:
					_dress(mm)
				_redress_picked()
		if turf != null and turf.mi != null and turf.mi.visible:
			turf.batches.update(cam, sun, -0.6)

## Another camera is about to look as well (AlbumEye): the plants it will see stand too, although the player's does not
## see them. [where it is, which way it looks, how wide (a tangent), how far]; [] = no more.
func also(eye: Array) -> void:
	_plants.also = eye
	_plants.again = true

func _build_plants() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 20
	var lists := {}   # kind -> variant -> [transform, tint, tile the plant has to clear for (or -1)]
	for kname: String in KINDS:
		lists[kname] = []
		for k in int(KINDS[kname][0]):
			(lists[kname] as Array).append([])
	var put := func(kname: String, x: float, z: float, s: float, y := NAN) -> void:
		x = clampf(x, 0.4, N - 0.4)   # nothing pokes through the cut faces
		z = clampf(z, 0.4, N - 0.4)
		if is_nan(y):
			y = _look_h(x, z) - 0.015
		var vi := rng.randi() % int(KINDS[kname][0])
		var xf := Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(s, s * rng.randf_range(0.9, 1.15), s)), Vector3(x, y, z))
		var k := rng.randf_range(0.86, 1.14)
		var warm := rng.randf_range(-0.09, 0.12)
		var key := int(floor(z)) * N + int(floor(x))
		if kname in BLOCKS and y > -9.0 and _on_deck(Vector2(x, z), 1.0):
			return   # stand: nothing in the way at the ends of a bridge
		if _ore.has(key) or (_ore_view.has(key) and KINDS[kname].size() > 2):
			return
		((lists[kname] as Array)[vi] as Array).append([xf, Color(k * (1.0 + warm), k, k * (1.0 - warm)), key])
	for j in N:
		for i in N:
			var x := i + 0.5
			var z := j + 0.5
			var wd := water_dist(x, z)
			match tiles[j * N + i]:
				JUNGLE:
					# how deep into the forest this tile is, from the clearing or river edge
					var deep := forest(x, z)
					var r := rng.randf()
					var s := rng.randf_range(0.88, 1.15)
					# edge: low, leafy, flowering; middle; heart: big crowns with emergents above
					var li := 0 if deep < 1.0 else (1 if deep < 2.4 else 2)
					var kname := _pick(_s["layers"][li], r)
					if li == 2:
						s += 0.08
					# far inside, where only the roof of the forest shows: half the trees, with crowns that close the gaps
					var dense := deep > DEEP
					if dense:
						kname = _pick(_s["layers"][2], r * 0.8) if (i + j) % 2 == 0 else ""
						s *= 1.25
					var ov := _open_view(x, z)
					if ov > 0 and kname != "":
						kname = "" if ov == 2 else "banana"
					elif ov == 0 and li < 2 and not (kname in TIMBER) and _fellable.has(j * N + i):
						# stand: what may be felled is a tree: a young one from the storey behind, among the shrubs of the edge
						for q in 7:
							var tree := _pick(_s["layers"][1], fmod(r + q * 0.37, 1.0))
							if tree in TIMBER:
								s *= 0.74 if li == 0 else 1.0
								if kname == "":   # (an extra throw of the dice: everything after it stays where it was)
									var dice := rng.state
									put.call(tree, x + rng.randf_range(-0.3, 0.3), z + rng.randf_range(-0.3, 0.3), s)
									rng.state = dice
								else:
									kname = tree
								break
					if kname != "":
						put.call(kname, x + rng.randf_range(-0.3, 0.3), z + rng.randf_range(-0.3, 0.3), s)
					for k in (2 if deep < 1.6 else (0 if dense else 1)):
						var u := rng.randf()
						var low := _pick(_s["low"], u)
						if low == "":
							low = "flower" if deep <= 1.6 else "fern"
						put.call(low, i + rng.randf(), j + rng.randf(), rng.randf_range(0.85, 1.4))
				ROCK:
					var hl := hill(x, z)
					var q := _loc(x, z)
					var front := absf(q.x - q.y) < 3.0 and q.x + q.y > 4.4
					if _on_ruin(x, z):   # the temples: grass between the stones, nothing more
						continue
					if site_id == 7 and not _on_knoll(x, z):
						if tea_raw(x, z) > TEA_TOP:   # the mossy forest above the tea
							if rng.randf() < 0.85:
								put.call(_s["crag"][rng.randi() % (_s["crag"] as Array).size()], x + rng.randf_range(-0.25, 0.25), z + rng.randf_range(-0.25, 0.25), rng.randf_range(0.5, 0.76))
							put.call(["fern", "bush"][rng.randi() % 2], i + rng.randf(), j + rng.randf(), rng.randf_range(0.9, 1.3))
							continue
						# rows of tea along the steps of the hill: each bush is moved on to the nearest row
						for e in 4:
							var px := i + 0.25 + 0.5 * (e % 2)
							var pz := j + 0.25 + 0.5 * (e >> 1)
							var r0 := tea_raw(px, pz)
							var g := Vector2(tea_raw(px + 0.1, pz) - r0, tea_raw(px, pz + 0.1) - r0) / 0.1
							var steep := g.length()
							if steep < 0.07 or r0 < TEA_STEP * 0.95 or r0 > TEA_TOP:
								continue
							var fr := r0 / TEA_STEP - floorf(r0 / TEA_STEP)
							var want := 0.36
							if 0.72 * TEA_STEP / steep > 0.75:   # a broad step carries two rows
								want = 0.18 if fr < 0.36 else 0.54
							var p := Vector2(px, pz) + g / steep * clampf((want - fr) * TEA_STEP / steep, -0.4, 0.4)
							if p.x < 0.4 or p.y < 0.4 or p.x > N - 0.4 or p.y > N - 0.4 or water_dist(p.x, p.y) < 0.5:
								continue
							var sz := rng.randf_range(0.92, 1.1)
							var xf := Transform3D(Basis(Vector3.UP, atan2(-g.x, -g.y)).scaled(Vector3(sz, sz * rng.randf_range(0.9, 1.1), sz)), Vector3(p.x, _look_h(p.x, p.y) - 0.02, p.y))
							var lum := rng.randf_range(0.88, 1.12)
							((lists["tea"] as Array)[rng.randi() % 2] as Array).append([xf, Color(lum, lum * rng.randf_range(0.98, 1.06), lum * 0.96), -1])
						continue
					if site_id == 5 and not _on_knoll(x, z):   # forest on the back of the limestone wall, nothing on its face
						var top := cliff_roof(x, z)
						if top > 0.0 and rng.randf() < 0.85:
							put.call(_s["crag"][rng.randi() % (_s["crag"] as Array).size()], x + rng.randf_range(-0.25, 0.25), z + rng.randf_range(-0.25, 0.25), rng.randf_range(0.55, 0.85), top - 0.12)
							put.call(["fern", "bush"][rng.randi() % 2], i + rng.randf(), j + rng.randf(), rng.randf_range(0.9, 1.3), top - 0.06)
						continue
					if site_id == 1:
						if _terrace(x, z) > 0.0 or (q.y < 3.4 and q.x > 2.0 and q.x < 21.0):
							var gh := Props.granite_h(q.x, q.y)   # stunted trees up to the tree line, then bare granite
							if gh > 0.4 and gh < 5.4 and _terrace(x, z) == 0.0:
								put.call("canopy", x, z, rng.randf_range(0.5, 0.72), (gh - 0.1) * _ms)
								put.call("bush", i + rng.randf(), z, 0.9, (gh - 0.1) * _ms)
							continue
						front = _open_view(x, z) == 2
					elif site_id > 1:
						front = false
						if _open_view(x, z) == 2:
							continue
						if site_id == 11 and not _on_knoll(x, z):
							Bengoh.clothe(put, rng, i, j, hl)
							continue
					if _on_knoll(x, z):   # an outcrop in the meadow: a bent tree, ferns, stones
						if rng.randf() < 0.3:
							put.call(_s["crag"][0], x, z, rng.randf_range(0.5, 0.65))
						for k in 2:
							put.call(["fern", "bush", "rock"][rng.randi() % 3], i + rng.randf(), j + rng.randf(), rng.randf_range(0.8, 1.5))
						continue
					if not front and rng.randf() < 0.62:
						put.call(_s["crag"][rng.randi() % (_s["crag"] as Array).size()] if hl < 3.4 else ("rain" if site_id == 0 else "rain2"), x, z, rng.randf_range(0.7, 0.95) * (1.0 if site_id == 0 else 0.62))
					if not front or rng.randf() < 0.4:
						put.call(["fern", "bush"][rng.randi() % 2], i + rng.randf(), j + rng.randf(), rng.randf_range(0.8, 1.2))
				GORGE:
					Bengoh.overgrow(put, rng, i, j)
				SAND:
					var inland := _shores.size() > 2 and shore(x, z) > 3.2 * K   # the open sand of an island: palms and wrack thin out
					if inland and rng.randf() < 0.62:
						continue
					if rng.randf() < float(_s.get("palms", 0.13)) * (0.45 if inland else 1.0):
						put.call("palm", x + rng.randf_range(-0.2, 0.2), z + rng.randf_range(-0.25, 0.1), rng.randf_range(0.9, 1.12))
					var u := rng.randf()
					if u < 0.1:
						put.call("rock", i + rng.randf_range(0.2, 0.8), j + rng.randf_range(0.2, 0.8), rng.randf_range(0.5, 1.0))
					elif u < 0.26:
						put.call("shells", i + rng.randf_range(0.2, 0.8), j + rng.randf_range(0.2, 0.8), rng.randf_range(0.9, 1.3))
					elif u < 0.31:
						put.call("driftwood", x, z, rng.randf_range(0.7, 0.9))
					elif u < 0.4 and shore(x, z) > 1.4:
						put.call("pandan", i + rng.randf_range(0.3, 0.7), j + rng.randf_range(0.3, 0.7), rng.randf_range(0.8, 1.2))
				GRASS:
					if wd < 1.3 and rng.randf() < 0.35:
						put.call(["flower", "fern", "rock", "bush"][rng.randi() % 4], i + rng.randf_range(0.2, 0.8), j + rng.randf_range(0.2, 0.8), rng.randf_range(0.75, 1.15))
	await Loading.step("trees")   # (as in _build_ground: a picture of the loading screen, when one is up)
	# life along the river: boulders with foam collars, reeds, lotus in the slack water
	var collars: Array = []
	if site_id == 0:
		var fz: float = _s["z0"]
		for p: Vector3 in [Vector3(-1.4, 1.95, 1.7), Vector3(-1.5, 2.6, 1.0), Vector3(1.55, 1.9, 1.3)]:   # corner stones where the pool narrows
			put.call("rock", river_x(fz + p.y * K) + p.x * K, fz + p.y * K, p.z)
		for k in int(LAND * 1.7):
			var z := rng.randf_range(fz + 2.0, SEA_Z - 1.0)
			var x := river_x(z) + rng.randf_range(-1.7, 1.7) * K
			var wd := water_dist(x, z)
			if absf(wd + 0.15) < 0.42 and not _on_bridge(z):
				var s := rng.randf_range(0.7, 1.5)
				put.call("rock", x, z, s, WATER_Y - 0.05 if wd < -0.15 else NAN)
				if wd < -0.22:
					collars.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(s, 1, s)), Vector3(x, WATER_Y + 0.014, z)))
		for k in int(LAND * 2.8):
			var z := rng.randf_range(fz, SEA_Z - 0.6)
			var side := -1.0 if rng.randf() < 0.62 else 1.0
			var x := river_x(z) + side * (float(_s["half"]) + float(_s["mouth"]) * smoothstep(SEA_Z - 5.0 * K, SEA_Z + 0.5, z)) + rng.randf_range(-0.15, 0.1) * side
			if absf(water_dist(x, z) + 0.05) < 0.16 and not _on_bridge(z):
				put.call("reeds", x, z, rng.randf_range(0.7, 1.15), WATER_Y - 0.02)
		for k in 14:   # lotus where the water stands still
			var z := fz + 2.6 + k * (SEA_Z - fz - 6.4) / 14.0
			var x := river_x(z) + (0.75 if k % 2 else -0.75) * K
			if water_dist(x, z) < -0.2 and not _on_bridge(z):
				put.call("lotus", x, z, 0.8 + 0.07 * (k % 4), WATER_Y + 0.004)
		# nipah palms crowd the muddy west bank near the river mouth
		for k in 5:
			var z := SEA_Z - 5.0 + k * 0.8
			put.call("nipah", river_x(z) - float(_s["half"]) - 0.75 - 0.25 * (k % 2), z, rng.randf_range(0.9, 1.15), -0.08)
	else:
		_river_life(put, rng, collars)
	# ponds in the meadow: reeds round the rim, lilies on the water
	for p: Array in ponds():
		for k in 16:
			var a := TAU * k / 16.0 + rng.randf_range(-0.15, 0.15)
			if k % 5 > 1:
				put.call("reeds", p[0] + cos(a) * p[2], p[1] + sin(a) * p[2], rng.randf_range(0.6, 1.0), WATER_Y - 0.02)
			elif k % 5 == 0:
				put.call("rock", p[0] + cos(a) * (p[2] + 0.1), p[1] + sin(a) * (p[2] + 0.1), rng.randf_range(0.7, 1.3))
		for k in 4:
			var a := k * 2.4 + 0.5
			put.call("lotus", p[0] + cos(a) * p[2] * 0.55, p[1] + sin(a) * p[2] * 0.55, rng.randf_range(0.7, 1.0), WATER_Y + 0.004)
	# grass tufts and wild flowers, gathered in drifts across the open ground
	for j in N:
		for i in N:
			if tiles[j * N + i] != GRASS:
				continue
			for k in 4:
				var x := i + rng.randf_range(0.04, 0.96)
				var z := j + rng.randf_range(0.04, 0.96)
				var drift := _noise.get_noise_2d(x * 4.0 + 300.0, z * 4.0) * 0.5 + 0.5
				var bank := smoothstep(1.6, 0.5, water_dist(x, z)) * 0.3
				if water_dist(x, z) > 0.3 and rng.randf() < smoothstep(0.38, 0.72, drift) * 0.6 + 0.06 + bank:
					put.call("tuft", x, z, rng.randf_range(0.8, 1.45))
			var bloom := _noise.get_noise_2d(i * 6.0 - 200.0, j * 6.0) * 0.5 + 0.5
			if rng.randf() < smoothstep(0.5, 0.75, bloom) * 0.55:
				put.call("wild", i + rng.randf_range(0.1, 0.9), j + rng.randf_range(0.1, 0.9), rng.randf_range(0.9, 1.3))
	# finer litter: taller clumps in the wild corners, pebbles near water and stone, fronds under the palms.
	# Positions are free of the tiles, denser where the noise says so. A separate generator keeps the rest where it was.
	var own := rng
	rng = RandomNumberGenerator.new()
	rng.seed = 77
	for k in int(900.0 * N * N / 1024.0):
		var x := rng.randf_range(0.6, N - 0.6)
		var z := rng.randf_range(0.6, N - 0.6)
		var kind := tile(int(x), int(z))
		if kind != GRASS and kind != SAND:
			continue
		var wd := water_dist(x, z)
		var wild := _noise.get_noise_2d(x * 5.0 + 60.0, z * 5.0) * 0.5 + 0.5
		var fringe := smoothstep(-2.2, -0.3, forest(x, z))
		if wd < 0.25:
			continue
		if kind == SAND:
			if rng.randf() < 0.22:
				put.call("pebbles", x, z, rng.randf_range(0.7, 1.3))
			elif rng.randf() < 0.1:
				put.call("frond", x, z, rng.randf_range(0.8, 1.2))
		elif rng.randf() < smoothstep(0.55, 0.8, wild) * 0.6 + fringe * 0.5 + smoothstep(1.4, 0.4, wd) * 0.35:
			put.call("clump", x, z, rng.randf_range(0.65, 1.15))
		elif rng.randf() < 0.12 + smoothstep(1.6, 0.4, wd) * 0.3:
			put.call("pebbles", x, z, rng.randf_range(0.6, 1.1))
		elif rng.randf() < fringe * 0.3:
			put.call("frond", x, z, rng.randf_range(0.7, 1.0))
	rng = own
	for kname: String in KINDS:
		await Loading.step("trees")
		Green.level = 0
		for vi in int(KINDS[kname][0]):
			var l: Array = (lists[kname] as Array)[vi]
			if l.is_empty():
				continue
			var b := MB.new()
			var luck := rng.state
			var body: ArrayMesh = null
			var after := luck
			if kname in Bodies.GRASS or kname in Bodies.FIRM:   # what the game takes it for, and the dice after it, do not hang on its looks
				body = Bodies.of(self, kname, vi, rng)
				after = rng.state
				rng.state = luck
				_grow(kname, vi, b, rng)
				rng.state = after
			else:
				_grow(kname, vi, b, rng)
				after = rng.state
			var xs: Array = []
			var tints: Array = []
			for e: Array in l:
				xs.append(e[0])
				tints.append(e[1])
			var mesh := b.build()
			var far_mesh: ArrayMesh = null
			var near_mesh: ArrayMesh = null
			if kname in SOFT:   # the same plant with more and smaller leaves
				rng.state = luck
				var nb := MB.new()
				Green.level = 2
				_grow(kname, vi, nb, rng)
				Green.level = 0
				rng.state = after
				near_mesh = nb.build()
			if heavy_kind(kname):   # same placement, simpler leaves and petals
				rng.state = luck
				var fb := MB.new()
				Props.lean = 2
				_grow(kname, vi, fb, rng)
				Props.lean = 1
				rng.state = after
				far_mesh = fb.build()
			var mi := _multi(mesh, xs, KINDS[kname][1], tints)
			var mm := mi.multimesh
			_plants.add(mm, far_mesh, xs, tints)
			if kname in LITTER:
				_litter.append(mi)
			_woods[mm] = [mesh, far_mesh, false, near_mesh]
			_names[mm] = kname
			if body == null:
				body = mesh
			_high[mm] = body.get_aabb().end.y
			if kname in BLOCKS:
				_girth[mesh] = _measure(body, kname)
			# The tile keeps a stable index even as the visible part of the batch changes.
			for q in l.size():
				var key: int = l[q][2]
				if not tufts.has(key):
					tufts[key] = []
				(tufts[key] as Array).append([mm, q, xs[q]])
		Green.level = 1
	if not collars.is_empty():
		var q := PlaneMesh.new()
		q.size = Vector2(1.05, 1.05)
		var m := _shader("res://shaders/fall.gdshader")
		m.set_shader_parameter("mode", 2)
		m.render_priority = 1
		q.material = m
		_multi(q, collars, false)

## Ponds of the meadow: every pool but the one under the falls and the mangrove creek.
static func ponds() -> Array:
	return _pools.slice(1 if site_id <= 2 or site_id == 5 else 0)

static func _on_pond(x: float, z: float) -> bool:
	for p: Array in ponds():
		if Vector2(x - p[0], z - p[1]).length() < p[2] + 1.0:
			return true
	return false

static func _on_knoll(x: float, z: float) -> bool:
	for k: Array in _knolls:
		if Vector2(x - k[0], z - k[1]).length() < k[2]:
			return true
	return false

static func _on_bar(x: float, z: float) -> bool:
	for p: Array in _s.get("bars", []):
		if absf(x - p[0]) < p[2] + 0.5 and absf(z - p[1]) < p[3] + 0.5:
			return true
	return false

func _on_bridge(z: float) -> bool:
	for e: Array in _s["bridges"]:
		var j: int = e[0]
		if z > j - 0.35 and z < j + 1.35:
			return true
	return false

## One-off natural curiosities, all baked into a single mesh; none stand on buildable ground.
func _build_landmarks() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 77
	var b := MB.new()
	var place := func(what: String, x: float, z: float, s: float, ry := 0.0, y := NAN) -> void:
		b.at(x, _look_h(x, z) if is_nan(y) else y, z, ry, s)
		_fellable.erase(int(z) * N + int(x))   # one-off pieces cannot be cleared away
		Callable(Props, what).call(b, rng)
	place.call("shrine_stone", 22.5 * K, 7.7 * K, 1.15, PI * 0.25)
	place.call("termite_mound", 32.5 * K, 7.8 * K, 1.0, 0.6)
	place.call("mushroom_log", 19.4 * K, 7.9 * K, 1.0, 0.5)
	place.call("mushroom_log", 8.6 * K, 21.4 * K, 0.9, -0.9)
	place.call("rafflesia", 41.6 * K, 7.4 * K, 1.0)
	place.call("rafflesia", 9.4 * K, 16.4 * K, 0.95)
	for k in 3:
		var z := SEA_Z - 1.7 + k * 0.7
		place.call("mangrove", river_x(z) - 2.7 * K + 0.5 * (k % 2), z, [1.0, 1.15, 0.8][k], rng.randf() * TAU, -0.16)
	for p: Vector3 in [Vector3(18.5, 0.75, 0.8), Vector3(27.2, 1.0, 0.9), Vector3(37.3, 0.7, 0.8), Vector3(3.2, 0.9, 0.8), Vector3(43.5, 1.3, 0.9)]:
		place.call("coral", p.x * K, SEA_Z + p.y * K, p.z, rng.randf() * TAU)
	b.reset()
	# skerries off the beach
	_skerries(b, rng, [[33.4, 42.0 + 3.2, 0.5], [34.0, 42.0 + 3.6, 0.3], [32.9, 42.0 + 3.7, 0.22], [9.6, 42.0 + 3.9, 0.4], [10.2, 42.0 + 3.6, 0.22], [45.9, 42.0 + 1.6, 0.36], [21.0, 42.0 + 4.6, 0.34]], Props._g("857c6d"))
	add_child(b.instance())

## Stones, reeds, lilies and palms along the water of sites 1 to 4.
func _river_life(put: Callable, rng: RandomNumberGenerator, collars: Array) -> void:
	var stone := func(x: float, z: float, s: float) -> void:
		var wd := water_dist(x, z)
		if _near_bridge(x, z):
			return
		put.call("rock", x, z, s, WATER_Y - 0.05 if wd < -0.15 else NAN)
		if wd < -0.15:
			stones.append(Vector3(x, z, 0.14 * s))
		if wd < -0.22:
			collars.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(s, 1, s)), Vector3(x, WATER_Y + 0.014, z)))
	match site_id:
		1:   # a rocky mountain stream, bouldery all the way down
			for k in int(LAND * 2.6):
				var z := rng.randf_range(11.4 * K, SEA_Z - 1.0)
				var x := river_x(z) + rng.randf_range(-1.6, 1.6) * K
				if absf(water_dist(x, z) + 0.15) < 0.45:
					stone.call(x, z, rng.randf_range(0.6, 1.35))
			for r: float in RAPIDS:
				for k in 5:
					stone.call(river_x(r) + (k * 0.44 - 0.88) * K, r + rng.randf_range(-0.25, 0.25), rng.randf_range(0.7, 1.15))
			for k in N:   # shingle shore
				stone.call(rng.randf_range(0.6, N - 0.6), rng.randf_range(SEA_Z - 0.4, SEA_Z + 1.3), rng.randf_range(0.5, 1.5))
			for k in int(LAND):
				var z := rng.randf_range(11.0 * K, SEA_Z - 1.5)
				put.call("fern" if k % 2 else "reeds", river_x(z) + (1.25 if k % 3 else -1.25) * K, z, rng.randf_range(0.7, 1.1), WATER_Y if k % 2 == 0 else NAN)
			# rice on the terraces
			for k in int(TERRACE[4]) - 1:
				var n := int(2.0 * (float(TERRACE[2]) - k * 0.78) * 3.4 * _ms)
				for q in n:
					var a := PI * (q + 0.5) / n
					for row in 2:
						var r := lerpf(terrace_r(k + 1, a), terrace_r(k, a), 0.36 + 0.34 * row) + rng.randf_range(-0.03, 0.03)
						var p := _out(TERRACE[0] + cos(a) * r, TERRACE[1] + sin(a) * r)
						put.call("paddy", p.x, p.y, rng.randf_range(0.8, 1.1), (k + 1) * float(TERRACE[3]) * _ms + 0.02)
		2:   # mangroves crowd the creek; stones along the western shore
			var creek: Array = _pools[0]
			for k in 22:
				var a := TAU * k / 22.0 + rng.randf_range(-0.15, 0.15)
				var r: float = creek[2] + rng.randf_range(-0.5, 0.15)
				var x: float = creek[0] + cos(a) * r
				var z: float = creek[1] + sin(a) * r
				if water_dist(x, z) < 0.25 and x < N - 0.6 and (x < creek[0] - 0.6 or z < creek[1] - 0.6):
					put.call("mangrove", x, z, rng.randf_range(0.75, 1.15), -0.18)
			for k in int(LAND * 0.8):
				var z := rng.randf_range(9.0 * K, SEA_Z - 3.0)
				stone.call(float(_shores[0]) + rng.randf_range(-1.1, -0.1), z, rng.randf_range(0.5, 1.3))
		3:   # reeds and lilies in the slack water, boulders in the rapids
			for k in int(LAND * 3.4):
				var z := rng.randf_range(0.8, SEA_Z - 0.6)
				var on_brook: bool = k % 3 == 0 and z < _brook[2] - 2.0
				var side := -1.0 if rng.randf() < 0.5 else 1.0
				var x := (brook_x(z) + side * (float(_brook[3]) + 0.05) * 1.25) if on_brook else (river_x(z) + side * (float(_s["half"]) + float(_s["mouth"]) * smoothstep(SEA_Z - 5.0 * K, SEA_Z + 0.5, z)))
				if absf(water_dist(x, z) + 0.05) < 0.2 and not _near_bridge(x, z):
					put.call("reeds", x, z, rng.randf_range(0.75, 1.25), WATER_Y - 0.02)
			for k in 48:
				var z := rng.randf_range(2.0, 10.6) * K
				var x := brook_x(z) + rng.randf_range(-1.6, 1.6) * K
				stone.call(x, z, rng.randf_range(0.8, 1.8))
			for k in int(LAND):
				var z := rng.randf_range(8.0 * K, SEA_Z - 2.0)
				stone.call(river_x(z) + (1.0 if k % 2 else -1.0) * rng.randf_range(1.95, 2.4) * K, z, rng.randf_range(0.7, 1.6))
			for k in 12:   # lilies in the slack water below the confluence and along the banks
				var z := 16.0 * K + k * (SEA_Z - 19.0 * K) / 12.0
				var x := river_x(z) + (1.55 if k % 3 else -1.55) * K
				if water_dist(x, z) < -0.2 and not _near_bridge(x, z):
					put.call("lotus", x, z, 0.85 + 0.06 * (k % 4), WATER_Y + 0.004)
			for k in 5:
				var z := SEA_Z - 5.6 + k * 0.8
				put.call("nipah", river_x(z) - float(_s["half"]) - 0.7 - 0.3 * (k % 2), z, rng.randf_range(0.9, 1.2), -0.06)
		4:   # wild sago and nipah on both banks, a boulder field upstream
			for k in int(LAND * 1.2):
				var z := rng.randf_range(10.0 * K, SEA_Z - 1.4)
				var side := -1.0 if k % 3 == 0 else 1.0
				var x := river_x(z) + side * (float(_s["half"]) + float(_s["mouth"]) * smoothstep(SEA_Z - 5.0 * K, SEA_Z + 0.5, z) + rng.randf_range(0.0, 0.25))
				if absf(water_dist(x, z)) < 0.35 and not _near_bridge(x, z):
					put.call("nipah" if k % 2 else "reeds", x, z, rng.randf_range(0.6, 0.95) if k % 2 else 1.1, -0.08)
			for k in 80:
				var z := rng.randf_range(0.8, 9.4 * K)
				var x := river_x(z) + rng.randf_range(-3.6, 3.6) * K
				if water_dist(x, z) < 0.3:
					stone.call(x, z, rng.randf_range(0.8, 2.3) * (1.0 if z < 7.0 * K else 0.7))
			for e: Array in _s["bars"]:
				put.call("driftwood", e[0], e[1], 1.1)
				for k in 3:
					put.call("rock", e[0] + rng.randf_range(-0.5, 0.5) * e[2], e[1] + rng.randf_range(-0.6, 0.6) * e[3], rng.randf_range(0.4, 0.7))
				put.call("tuft", e[0] + 0.2, e[1] - 0.5, 1.3)

		5:   # a clear stream out of the rock: stones and ferns, a few lilies where it slows
			for k in int(LAND * 2.0):
				var z := rng.randf_range(9.4 * K, SEA_Z - 1.0)
				var x := river_x(z) + rng.randf_range(-1.5, 1.5) * K
				if absf(water_dist(x, z) + 0.15) < 0.45:
					stone.call(x, z, rng.randf_range(0.6, 1.3))
			for k in int(LAND):
				var z := rng.randf_range(10.0 * K, SEA_Z - 1.5)
				put.call("fern" if k % 2 else "reeds", river_x(z) + (1.1 if k % 3 else -1.1) * K, z, rng.randf_range(0.7, 1.1), WATER_Y if k % 2 == 0 else NAN)
			for k in 8:
				var z := 14.0 * K + k * (SEA_Z - 18.0 * K) / 8.0
				var x := river_x(z) + (0.6 if k % 2 else -0.6) * K
				if water_dist(x, z) < -0.2 and not _near_bridge(x, z):
					put.call("lotus", x, z, 0.8 + 0.06 * (k % 4), WATER_Y + 0.004)
		7:   # a cold stream over stones all the way down, ferns and flowers on its banks
			for k in int(LAND * 2.4):
				var z := rng.randf_range(0.8, SEA_Z - 1.0)
				var x := river_x(z) + rng.randf_range(-1.3, 1.3) * K
				if absf(water_dist(x, z) + 0.1) < 0.4:
					stone.call(x, z, rng.randf_range(0.6, 1.4))
			for k in int(LAND):
				var z := rng.randf_range(9.0 * K, SEA_Z - 1.5)
				put.call("fern" if k % 3 else "flower", river_x(z) + (1.0 if k % 2 else -1.0) * (float(_s["half"]) + 0.3), z, rng.randf_range(0.7, 1.1))
		9:   # the lake: carpets of lotus off the shore, reeds and pandan at its edge; reeds down the river
			for k in int(900 * K * K):   # (so many to the tile, whatever the size of the land)
				var x := rng.randf_range(19.0, 43.0) * K
				var z := rng.randf_range(12.0, 32.0) * K
				var wd := water_dist(x, z)
				if wd < -0.3 and wd > -2.9 * K and sin(x / K * 0.8 + 0.6) + cos(z / K * 0.7) > -0.5 and river_dist(x, z) > 0.6:
					put.call("lotus", x, z, rng.randf_range(0.8, 1.2), WATER_Y + 0.004)
				elif absf(wd) < 0.28 and k % 3 == 0:
					put.call(["reeds", "pandan", "reeds", "fern"][k % 4], x, z, rng.randf_range(0.8, 1.2), WATER_Y if wd < 0.0 and k % 4 != 1 else NAN)
			for k in int(LAND * 0.7):
				var z := rng.randf_range(29.0 * K, SEA_Z - 1.0)
				var side := 1.0 if k % 2 else -1.0
				if not _near_bridge(river_x(z), z):
					put.call("reeds", river_x(z) + side * (float(_s["half"]) + float(_s["mouth"]) * smoothstep(SEA_Z - 5.0 * K, SEA_Z + 0.5, z) - 0.1), z, rng.randf_range(0.8, 1.1), WATER_Y)
		10:   # a slow brown river: reeds and lilies; wild rice gone to seed on the low ground beside it
			for k in int(LAND * 1.6):
				var z := rng.randf_range(1.0, SEA_Z - 1.0)
				var side := 1.0 if k % 2 else -1.0
				var x := river_x(z) + side * (float(_s["half"]) + float(_s["mouth"]) * smoothstep(SEA_Z - 5.0 * K, SEA_Z + 0.5, z) + rng.randf_range(-0.15, 0.2))
				if not _near_bridge(x, z):
					put.call(["reeds", "reeds", "fern", "bush"][k % 4], x, z, rng.randf_range(0.8, 1.15), WATER_Y if k % 4 < 2 else NAN)
			for k in 10:
				var z := 6.0 * K + k * (SEA_Z - 10.0 * K) / 10.0
				var x := river_x(z) + (0.6 if k % 2 else -0.6) * K
				if water_dist(x, z) < -0.2 and not _near_bridge(x, z):
					put.call("lotus", x, z, 0.8 + 0.06 * (k % 4), WATER_Y + 0.004)
			for k in int(26 * K * K):   # sugar palms standing alone in the plain
				var at := Vector2(rng.randf_range(10.0, 42.0) * K, rng.randf_range(8.0 * K, SEA_Z - 4.0))
				if tile(int(at.x), int(at.y)) == GRASS and water_dist(at.x, at.y) > 1.0 and Vector2(at.x - 25.0 * K, at.y - 18.0 * K).length() > 5.0 * K:
					put.call("palm", at.x, at.y, rng.randf_range(0.85, 1.1))
			for c: Vector2 in [Vector2(26.5, 11.0), Vector2(35.5, 22.0), Vector2(27.0, 34.5), Vector2(12.5, 33.0), Vector2(36.0, 35.0)]:
				for k in int(46 * K * K):
					var at := (c + Vector2(rng.randf_range(-1.7, 1.7), rng.randf_range(-1.5, 1.5))) * K
					if water_dist(at.x, at.y) > 0.5 and tile(int(at.x), int(at.y)) == GRASS:
						put.call("paddy", at.x, at.y, rng.randf_range(0.8, 1.1))
		6:   # nipah and reeds on every bank, mangroves where the arms meet the sea, snags in the stream
			for k in int(520 * K * K):   # (so many to the tile, whatever the size of the land)
				var x := rng.randf_range(0.8, N - 0.8)
				var z := rng.randf_range(0.8, SEA_Z + 0.6)
				var wd := water_dist(x, z)
				if absf(wd + 0.02) > 0.26:
					continue
				if z > SEA_Z - 6.5 * K and k % 3 == 0:
					put.call("mangrove", x, z, rng.randf_range(0.7, 1.05), -0.16)
				elif k % 4 == 1:
					put.call("nipah", x, z, rng.randf_range(0.6, 0.95), -0.08)
				else:
					put.call("reeds", x, z, rng.randf_range(0.75, 1.2), WATER_Y - 0.02)
			for k in int(26 * K * K):   # lilies in the creeks and the oxbow
				var x := rng.randf_range(1.0, N - 1.0)
				var z := rng.randf_range(18.0, 32.0) * K
				if water_dist(x, z) < -0.3 and water_dist(x, z) > -0.75:
					put.call("lotus", x, z, rng.randf_range(0.75, 1.0), WATER_Y + 0.004)
			for k in int(14 * K * K):
				var x := rng.randf_range(2.0, N - 2.0)
				var z := rng.randf_range(3.0 * K, SEA_Z - 2.0)
				if absf(water_dist(x, z) + 0.3) < 0.25:
					stone.call(x, z, rng.randf_range(0.6, 1.1))

	if site_id > 2 and _shores.is_empty():   # green river shores
		# ...but where surf breaks on the sand no reeds stand in it: beach creepers and what the tide leaves, above its reach.
		# (The same numbers are drawn either way, so that everything after this stands where it always stood.)
		var beach := sea_beach()
		var kinds := ["vine", "husk", "bush", "vine", "pandan"] if beach else ["reeds", "fern", "bush", "reeds", "pandan"]
		for k in 66:
			var x := rng.randf_range(14.0 * K, N - 0.6)
			if site_id > 4 and water_dist(x, SEA_Z - 0.6) < 0.2:
				continue   # (the mouth of a river)
			put.call(kinds[k % 5], x, SEA_Z + 0.25 * sin(x * 0.55) - rng.randf_range(0.0, 0.5) - (0.95 if beach else 0.0), rng.randf_range(0.7, 1.1), WATER_Y if k % 5 == 0 and not beach else NAN)

func _near_bridge(x: float, z: float) -> bool:
	for e: Vector2 in _bridge_ends:
		if absf(z - e.y) < 0.95 and absf(x - e.x) < 1.2:
			return true
	return bridge.has(Vector2i(int(floor(x)), int(floor(z))))

# ---------- Gunung Kinabalu ----------

## The tall cascade off the granite: a long leap, then ledge after ledge down to the pool.
func _fall_kinabalu(st: Dictionary) -> void:
	var path: Array = []
	for k in 6:   # a white thread down the gully in the granite
		var p := _fall_pt(1.5 + k * 0.28, 0.0, 0.0)
		path.append([1.5 + k * 0.28, maxf(Props.granite_h(p.x, p.z) + 0.12, 5.6), 0.07 + 0.02 * k, 0.45])
	_sheet(st, path + [[3.3, 5.5, 0.2, 0.1], [3.55, 5.3, 0.24, 0.1], [3.72, 4.7, 0.26, 0.3], [3.82, 4.0, 0.3, 0.7], [3.92, 3.72, 0.38, 1.0],
		[4.12, 3.62, 0.42, 0.5], [4.34, 3.5, 0.42, 0.1], [4.48, 3.1, 0.42, 0.2], [4.58, 2.55, 0.46, 0.8], [4.68, 2.36, 0.52, 1.0], [4.92, 2.26, 0.54, 0.4], [5.16, 2.12, 0.52, 0.1],
		[5.3, 1.7, 0.52, 0.4], [5.4, 1.28, 0.58, 1.0], [5.6, 1.2, 0.6, 0.5], [5.9, 1.08, 0.58, 0.1], [6.06, 0.7, 0.58, 0.3], [6.16, 0.15, 0.66, 0.9], [6.28, -0.1, 0.74, 1.0]], 0.0)
	_fall_mesh(st)
	var at := _out(8.42, 6.78)
	_foam_disc(at.x, at.y, Vector2(2.2, 1.5) * _ms, 1)
	for e: Array in [[_fall_pt(6.35, 0.0, 0.1), 14, 0.45, 1.0], [_fall_pt(5.5, 0.0, 1.35), 6, 0.3, 0.6], [_fall_pt(4.7, 0.0, 2.5), 6, 0.3, 0.7], [_fall_pt(3.95, 0.0, 3.85), 8, 0.3, 0.8]]:
		_spray(e[0], e[1], e[2], e[3])

func _cliff_kinabalu(b: MB, rng: RandomNumberGenerator, wet: Color) -> void:
	var stone := Props._g("9f9a92")
	var put := func(s: float, w: float, top: float, rad: Vector3, col: Color, moss: float, seg := 8) -> void:
		var p := _fall_pt(s, w, 0.0)
		b.at(p.x, 0, p.z, 0.3)
		Props._boulder(b, 0, top - rad.y, 0, rad, col, rng, moss, seg)
	# walls behind each leap
	for e: Array in [[3.35, 5.28, 2.6, 0.5], [4.12, 3.52, 2.0, 0.5], [4.9, 2.16, 1.7, 0.52], [5.72, 1.1, 1.5, 0.52]]:
		put.call(e[0], 0.0, e[1], Vector3(0.66, e[2], e[3]), wet, 0.0)
	# shoulders stepping down either side
	for side: float in [-1.0, 1.0]:
		for e: Array in [[3.5, 0.82, 5.3, 0.55, 2.4], [3.95, 0.9, 4.2, 0.5, 2.0], [4.3, 1.3, 3.7, 0.6, 2.2], [4.5, 0.85, 3.0, 0.38, 1.6], [4.95, 1.1, 2.55, 0.5, 1.7], [5.2, 1.65, 2.3, 0.6, 1.8],
				[5.4, 0.95, 1.75, 0.38, 1.4], [5.8, 1.2, 1.3, 0.48, 1.3], [6.1, 0.98, 0.7, 0.34, 0.9], [6.2, 1.6, 0.75, 0.5, 1.0], [6.5, 1.22, 0.3, 0.32, 0.6]]:
			put.call(e[0] + rng.randf_range(-0.07, 0.07), side * (e[1] + rng.randf_range(-0.08, 0.1)), e[2] + rng.randf_range(-0.2, 0.2), Vector3(e[3] * rng.randf_range(0.9, 1.15), e[4], e[3]), stone.lerp(wet, smoothstep(1.3, 0.85, e[1]) * 0.7), 0.8)
	for e: Array in [[6.55, -0.95, 0.12, 0.24], [6.8, 1.0, 0.08, 0.26], [6.5, 0.7, 0.05, 0.16]]:
		put.call(e[0], e[1], e[2], Vector3(e[3] * 1.2, 0.4, e[3]), wet, 0.35, 7)
	# granite blocks shed by the mountain, half sunk in the forest slope
	for k in 26:
		var x := rng.randf_range(0.8, 21.0)
		var z := rng.randf_range(3.6, 6.4)
		if absf(x - 6.35 - z * 0.31) < 2.0 or _lh(x, z) < 0.15:
			continue
		var s := rng.randf_range(0.26, 0.6)
		b.at(x, 0, z, rng.randf() * TAU)
		Props._boulder(b, 0, _lh(x, z) - s * 0.7, 0, Vector3(s * 1.1, s * rng.randf_range(1.2, 1.9), s), stone.darkened(rng.randf() * 0.15), rng, 0.6)
	# ferns in the spray
	b.reset()
	for e: Array in [[4.05, -1.1, 4.0, 0.9], [4.1, 1.1, 4.0, 0.9], [4.75, -1.2, 2.75, 1.0], [4.8, 1.3, 2.7, 1.0], [5.5, 1.2, 1.85, 0.9], [5.55, -1.25, 1.8, 0.9], [6.2, 1.55, 0.8, 0.9], [6.25, -1.55, 0.75, 0.9]]:
		var p := _fall_pt(e[0], e[1], e[2])
		b.at(p.x, p.y, p.z, rng.randf() * TAU, e[3])
		Props.fern(b, rng)
	b.reset()

func _landmarks_kinabalu() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 95
	var rock := MB.new()
	var back := MB.new()
	Props.granite(rock, rng, back)
	_mark.add_child(rock.instance())
	var b := MB.new()
	_build_terraces(b, rng)
	_mark.add_child(b.instance())
	_behind([_mark.get_child(-2), back.instance(), _mark.get_child(-1)])
	b = MB.new()
	_place(b, rng, "rafflesia", 17.4, 8.3, 1.35)
	_place(b, rng, "rafflesia", 11.0, 17.4, 1.15)
	_place(b, rng, "rafflesia", 25.6, 8.2, 1.1)
	_place(b, rng, "shrine_stone", 27.2, 7.9, 1.1, PI * 0.25)
	_place(b, rng, "mushroom_log", 24.4, 8.1, 1.0, 0.5)
	for p: Vector2 in [Vector2(20.4, 8.4), Vector2(23.4, 8.0), Vector2(8.6, 21.4), Vector2(11.4, 13.4)]:
		_place(b, rng, "pitcher", p.x, p.y, 1.7, rng.randf() * TAU)
	b.reset()
	add_child(b.instance())
	# cloud caught on the mountain's waist (landmark frame)
	_mist([[4.0, 6.6, 5.0, 5.0, 2.2], [11.6, 6.4, 5.2, 6.5, 2.6], [17.4, 5.6, 5.0, 5.6, 2.2], [14.0, 8.2, 4.4, 4.4, 1.6], [8.6, 8.6, 4.6, 3.6, 1.3]])

## What ends at the edge of the land and is never seen from behind in the usual view, a mountain, terraces: it goes on beyond the
## edge as in a mirror, as the woods do (Outland). There only while the view is turned (CamRig.spin).
var backs: Array[MeshInstance3D] = []

func _behind(list: Array) -> void:
	for e: MeshInstance3D in list:
		for side: float in [1.0, -1.0]:
			if side > 0.0 and e.get_parent() != null:   # (it stands there)
				continue
			var mi := MeshInstance3D.new()
			mi.mesh = e.mesh
			mi.scale.z = side
			mi.visible = false
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			_mark.add_child(mi)
			backs.append(mi)
		if e.get_parent() == null:
			e.free()

## Flat against the edge at first, and there in full when one comes to look from the side: nothing jumps up behind the mountain.
func show_backs(a: float) -> void:
	for mi in backs:
		mi.visible = a != 0.0
		if mi.scale.z < 0.0:
			mi.scale.z = -lerpf(0.04, 1.0, smoothstep(0.1, 0.7, absf(a)))

func _place(b: MB, rng: RandomNumberGenerator, what: String, x: float, z: float, s: float, ry := 0.0) -> void:
	x *= K   # (the callers give positions on the land of 48 tiles)
	z *= K
	b.at(x, _look_h(x, z), z, ry, s)
	_fellable.erase(int(z) * N + int(x))   # one-off pieces cannot be cleared away
	Callable(Props, what).call(b, rng)

## Kadazan-Dusun hill rice: flooded steps held by earth walls, with a field hut on top.
func _build_terraces(b: MB, rng: RandomNumberGenerator) -> void:
	var seg := 40
	var c := Vector3(TERRACE[0], 0, TERRACE[1])
	var up := Vector3.UP
	var rim := func(k: int, a: float, f: float) -> Vector3:
		var r := terrace_r(k, a) * f
		return Vector3(c.x + cos(a) * r, 0, c.z + 0.02 + sin(a) * r)
	for k in int(TERRACE[4]):
		var y0: float = k * TERRACE[3]
		var y1: float = (k + 1) * TERRACE[3]
		var lip := y1 + 0.07
		var last := k == int(TERRACE[4]) - 1
		for q in seg:
			var a0 := PI * q / seg
			var a1 := PI * (q + 1) / seg
			var o0: Vector3 = rim.call(k, a0, 1.0)
			var o1: Vector3 = rim.call(k, a1, 1.0)
			var wall := Props._g("8d7a5c").lerp(Props._g("6f7d45"), rng.randf() * 0.7)
			Props._facet(b, o0 + up * (y0 - 0.1), o1 + up * (y0 - 0.1), o1 + up * lip, wall, c)
			Props._facet(b, o0 + up * (y0 - 0.1), o1 + up * lip, o0 + up * lip, wall.darkened(0.06), c)
			# grassy bund along the edge
			var i0 := o0.lerp(c, 0.17 / maxf(0.5, o0.distance_to(c)))
			var i1 := o1.lerp(c, 0.17 / maxf(0.5, o1.distance_to(c)))
			var bund := Props._g("8fb24c").lerp(Props._g("a9bd58"), rng.randf())
			Props._facet(b, o0 + up * lip, o1 + up * lip, i1 + up * lip, bund, c - up * 9.0)
			Props._facet(b, o0 + up * lip, i1 + up * lip, i0 + up * lip, bund, c - up * 9.0)
			# tread: water that mirrors the sky, stubble on the top step
			var n0: Vector3 = c if last else rim.call(k + 1, a0, 0.97)
			var n1: Vector3 = c if last else rim.call(k + 1, a1, 0.97)
			var f := b.solid
			var v0 := f.v.size()
			var tread := Props._g("8aa04c") if last else Props._g("7d9c74")
			for p: Vector3 in [i0, i1, n1, n0]:
				f.v.append(p + up * y1); f.n.append(up); f.c.append(Color(tread.r, tread.g, tread.b, 1.0)); f.uv.append(Vector2(p.x, p.z)); f.uv2.append(Vector2(MB.COL if last else MB.PADDY, 0))
			b._face(f, v0, v0 + 1, v0 + 2)
			b._face(f, v0, v0 + 2, v0 + 3)
	b.at(TERRACE[0], float(TERRACE[3]) * TERRACE[4], 0.6, 0.2, 0.95)
	for s: float in [-0.3, 0.3]:
		for q: float in [-0.25, 0.25]:
			b.cyl(0.025, 0.03, 0.62, s, 0, q, Props._g("6e4f34"), MB.WOOD, 5)
	b.box(0.7, 0.04, 0.6, 0, 0.2, 0, Props._g("a97f50"), MB.WOOD)
	b.roof(0.98, 0.36, 0.92, 0, 0.6, 0, MB.C("a08a5a"), false, 0.35, 0.08, 0.04, 0.04)
	b.reset()

## Banks of cloud: soft cards turned to the camera. Each is [x, y, z, width, height] in the landmark's frame.
func _mist(list: Array) -> void:
	var q := QuadMesh.new()
	var m := _shader("res://shaders/fall.gdshader")
	m.set_shader_parameter("mode", 3)
	m.render_priority = 4
	q.material = m
	var xs: Array = []
	var face := Basis.looking_at(-CamRig.DIR.normalized(), Vector3.UP)
	for e: Array in list:
		xs.append(Transform3D(face.scaled_local(Vector3(e[3], e[4], 1.0)), Vector3(e[0], e[1], e[2])))
	_banks.append([_multi(q, xs, false, [], _mark).multimesh, xs, m])

var _banks: Array = []       # [MultiMesh, how they stand for the usual view, what they are made of]
var _banks_at := 0.0
var _banks_way := Vector4.ZERO

## The cloud that hangs behind a place in the usual view hangs before it when the view is turned: from close by it thins out there.
## at: the place looked at, much: how much of it goes.
func part_banks(at: Vector3, much: float) -> void:
	var way := CamRig.toward() * much
	var e := Vector4(at.x, at.z, way.x, way.y) if much > 0.0 else Vector4.ZERO
	if e != _banks_way:
		_banks_way = e
		for b: Array in _banks:
			(b[2] as ShaderMaterial).set_shader_parameter("aside", e)

func _turn_banks() -> void:
	_banks_at = CamRig.spin
	var b := Basis(Vector3.UP, _banks_at)
	for e: Array in _banks:
		for k in (e[1] as Array).size():
			var x: Transform3D = e[1][k]
			(e[0] as MultiMesh).set_instance_transform(k, Transform3D(b * x.basis, x.origin))

# ---------- Pulau Langkawi ----------

func _landmarks_langkawi() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 31
	var b := MB.new()
	# the drowned limestone hills: stacks standing in the western sea [x, z, radius, height] (landmark frame)
	for p: Array in [[2.6, 4.4, 1.3, 5.0], [1.3, 5.6, 0.95, 3.4], [3.3, 9.0, 0.5, 1.8], [1.9, 12.4, 1.15, 4.6], [2.9, 13.7, 0.7, 2.4], [0.95, 13.9, 0.7, 2.9], [2.4, 19.4, 1.0, 3.2], [1.35, 20.6, 0.75, 2.1], [3.7, 21.8, 0.3, 0.8], [1.5, 25.6, 0.8, 2.6], [2.6, 26.6, 0.45, 1.3], [1.7, 33.2, 0.95, 2.4], [3.0, 34.4, 0.5, 1.2], [36.9, 32.8, 0.7, 1.6], [37.4, 31.6, 0.4, 0.9]]:
		b.at(p[0], (WATER_Y - 0.03) / _ms, p[1], rng.randf() * TAU)
		Props.karst(b, rng, p[2], p[3])
		var w := _out(p[0], p[1])
		snags.append(Vector3(w.x, w.y, float(p[2]) * _ms))
		rocks.append(Vector4(w.x, w.y, float(p[2]) * _ms, float(p[3]) * _ms))
		_foam_disc(w.x, w.y, Vector2(p[2], p[2]) * 3.3 * _ms, 2, WATER_Y + 0.045)
	# the limestone range behind the bay
	for p: Array in [[7.4, 1.8, 1.4, 5.6], [9.7, 1.5, 1.5, 6.8], [12.1, 1.7, 1.25, 5.2], [14.4, 1.4, 1.45, 6.1], [16.8, 1.7, 1.2, 4.4], [19.2, 1.4, 1.35, 5.4], [21.6, 1.6, 1.15, 4.3], [24.0, 1.4, 1.3, 5.0], [26.4, 1.7, 1.05, 3.6], [28.6, 1.4, 1.1, 3.9], [30.8, 1.7, 0.8, 2.5], [13.2, 3.3, 0.7, 2.6], [8.8, 3.5, 0.8, 3.1], [18.0, 3.2, 0.7, 2.3], [25.2, 3.3, 0.65, 2.1]]:
		b.at(p[0], _lh(p[0], p[1]) * 0.6 - 0.1, p[1], rng.randf() * TAU)
		Props.karst(b, rng, p[2], p[3], false)
		var w := _out(p[0], p[1])
		rocks.append(Vector4(w.x, w.y, float(p[2]) * _ms, (_lh(p[0], p[1]) * 0.6 + float(p[3])) * _ms))
	# and a last stump of it, standing in the meadow
	for k: Array in _knolls:
		for e: Array in [[0.0, 0.0, 0.62, 2.0], [0.62, 0.3, 0.34, 1.0], [-0.35, 0.6, 0.26, 0.7]]:
			var p := _loc(k[0] + e[0], k[1] + e[1])
			b.at(p.x, 0.1, p.y, rng.randf() * TAU)
			Props.karst(b, rng, e[2], e[3], false)
	_mark.add_child(b.instance())
	b = MB.new()
	# coral gardens in the clear shallows and skerries off the points
	for k in 24:
		var a := rng.randf()
		var x: float = float(_shores[0]) - rng.randf_range(0.8, 1.6) if k % 3 == 0 else (float(_shores[1]) + rng.randf_range(0.8, 1.9) if k % 3 == 1 else lerpf(12.0 * K, N - 8.0 * K, a))
		var z := lerpf(14.0 * K, SEA_Z - 4.0, a) if k % 3 < 2 else SEA_Z + rng.randf_range(0.7, 1.3)
		if water_dist(x, z) < -0.35:
			b.at(x, _look_h(x, z), z, a * TAU, rng.randf_range(0.7, 1.0))
			Props.coral(b, rng)
	b.reset()
	_skerries(b, rng, [[33.4, 42.0 + 3.2, 0.45], [34.1, 42.0 + 3.6, 0.3], [14.4, 42.0 + 3.8, 0.4], [48.0 - 1.2 / K, 37.0, 0.35], [48.0 - 0.9 / K, 21.0, 0.3]], Props._g("a39e94"))
	# fishing boats at anchor in the lee of the stacks
	for p: Array in [[5.2, 13.6, 0.5], [5.6, 21.6, -0.4], [5.0, 36.0, 0.3]]:
		_moor(p[0], p[1], p[2])
	_place(b, rng, "shrine_stone", 27.4, 7.0, 1.1, PI * 0.25)
	_place(b, rng, "termite_mound", 34.4, 6.6, 1.0, 0.6)
	_place(b, rng, "mushroom_log", 17.4, 7.2, 1.0, 0.4)
	b.reset()
	add_child(b.instance())
	_birds([[4.2, 18.1, 7.4, 3.0, 0.5], [3.2, 9.4, 9.0, 2.6, -0.42], [12.0, 5.6, 10.0, 3.6, 0.36], [28.0, 5.0, 8.6, 3.4, -0.34]], false)

## Rocks awash in open water, each [x, z, size], with a collar of foam.
func _skerries(b: MB, rng: RandomNumberGenerator, list: Array, col: Color) -> void:
	for p: Array in list:
		var s: float = p[2]
		var x: float = p[0] * K   # (given for the land of 48 tiles, like the depth beyond the shore line)
		var z: float = SEA_Z + (float(p[1]) - 42.0) * K if float(p[1]) > 41.0 else float(p[1]) * K
		Props._boulder(b, x, -0.5, z, Vector3(s, 0.5 + s * 0.75, s), col, rng, 0.45, 8)
		snags.append(Vector3(x, z, s * 0.95))
		_foam_disc(x, z, Vector2(s, s) * 3.5, 2, WATER_Y + 0.045)

func _drift_log(b: MB, x: float, z: float) -> void:
	x *= K
	b.tube(PackedVector3Array([Vector3(x, -0.12, z), Vector3(x + 0.8, 0.02, z + 0.2), Vector3(x + 1.7, 0.16, z + 0.1)]), 0.11, Props._g("77583c"), MB.BARK, 6, 0.06, 0.4)
	b.tube(PackedVector3Array([Vector3(x + 0.9, 0.0, z + 0.2), Vector3(x + 1.2, 0.3, z - 0.1)]), 0.04, Props._g("77583c"), MB.BARK, 4, 0.02, 0.4)

# ---------- Taman Negara ----------

## The tualang trees, x, z, height. The canopy walkway joins the first three; the rest stand alone in the forest.
const GIANTS := [Vector3(16.4 * K, 11.4 * K, 13.0), Vector3(21.4 * K, 5.4 * K, 14.6), Vector3(4.4 * K, 17.0 * K, 12.2), Vector3(15.2 * K, 3.4 * K, 12.6), Vector3(36.6 * K, 3.4 * K, 13.4), Vector3(45.0 * K, 11.4 * K, 12.4), Vector3(3.6 * K, 7.4 * K, 12.8)]

func _landmarks_negara() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 12
	var b := MB.new()
	for g: Vector3 in GIANTS:
		b.at(g.x, _look_h(g.x, g.y), g.y, rng.randf() * TAU)
		Props.tualang(b, rng, g.z)
	# the canopy walkway: platforms on the three giants, rope bridges between them
	var deck := [4.8, 5.3, 4.5]
	for k in deck.size():
		b.at(GIANTS[k].x, 0, GIANTS[k].y)
		Props.tree_platform(b, deck[k], k == 0)
	b.reset()
	var stop := func(k: int, to: int) -> Vector3:
		var g := Vector3(GIANTS[k].x, deck[k], GIANTS[k].y)
		return g + Vector3(GIANTS[to].x - g.x, 0, GIANTS[to].y - g.z).normalized() * 0.72
	Props.rope_walk(b, stop.call(0, 1), stop.call(1, 0), 0.7)
	Props.rope_walk(b, stop.call(0, 2), stop.call(2, 0), 1.2)
	_place(b, rng, "rafflesia", 29.6, 6.2, 1.2)
	_place(b, rng, "rafflesia", 18.4, 12.6, 1.1)
	_place(b, rng, "shrine_stone", 35.4, 5.9, 1.15, PI * 0.25)
	_place(b, rng, "termite_mound", 39.0, 5.6, 1.1, 0.6)
	_place(b, rng, "mushroom_log", 31.0, 6.3, 1.0, 0.5)
	_place(b, rng, "mushroom_log", 17.6, 15.6, 1.0, 0.7)
	b.reset()
	_skerries(b, rng, [[18.0, 42.0 + 2.8, 0.6], [18.8, 42.0 + 3.2, 0.34], [38.6, 42.0 + 3.4, 0.5]], Props._g("7f7461"))
	_drift_log(b, 30.6, SEA_Z + 1.9 * K)
	add_child(b.instance())
	_birds([[13.0, 13.0, 7.4, 4.2, 0.45], [15.0, 18.0, 6.4, 3.6, 0.4], [38.0, 9.0, 8.0, 4.0, -0.36]], true)
	_mist([[4.5, 5.8, 5.0, 6.5, 2.2], [26.0, 5.6, 2.0, 7.0, 2.1], [40.0, 5.4, 2.4, 7.0, 2.0], [13.0, 6.0, 7.0, 5.0, 1.6]])

# ---------- Batang Rajang ----------

func _landmarks_rajang() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 64
	var b := MB.new()
	Props.pinnacles(b, rng, Rect2(11.8, 0.6, 16.4, 3.4), 76, _lh)   # landmark frame
	_mark.add_child(b.instance())
	b = MB.new()
	# a great belian (ironwood) on the river bank, where the hornbills perch
	b.at(BELIAN.x, _look_h(BELIAN.x, BELIAN.y), BELIAN.y, 0.6)
	Props.tualang(b, rng, BELIAN.z)
	b.at(BELIAN.x + 0.5, BELIAN.z * 1.06, BELIAN.y + 0.5, 0.9, 2.0)
	Props.hornbill_perched(b)
	_place(b, rng, "rafflesia", 20.4, 6.7, 1.2)
	_place(b, rng, "shrine_stone", 29.4, 6.9, 1.1, PI * 0.25)
	_place(b, rng, "mushroom_log", 32.4, 6.6, 1.0, 0.5)
	b.reset()
	_skerries(b, rng, [[17.4, 42.0 + 2.9, 0.55], [18.2, 42.0 + 3.3, 0.32], [40.0, 42.0 + 3.2, 0.46], [4.6, 42.0 + 3.7, 0.42]], Props._g("80766a"))
	_drift_log(b, 28.0, SEA_Z + 2.2 * K)
	add_child(b.instance())
	_birds([[14.5, 12.0, 7.6, 4.0, 0.42], [21.5, 7.0, 9.0, 4.4, 0.34], [9.5, 20.0, 6.4, 3.2, -0.4], [36.0, 8.0, 8.4, 4.0, 0.3]], true)
	_mist([[14.6, 4.4, 4.8, 5.6, 1.8], [20.6, 4.2, 4.8, 6.0, 1.9], [27.0, 4.6, 3.6, 5.6, 1.8], [2.0, 5.0, 2.0, 5.0, 1.7], [33.0, 4.4, 2.6, 5.4, 1.7]])

# ---------- Gua Niah ----------

func _landmarks_niah() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 207
	var b := MB.new()
	Props.limestone_wall(b, rng)
	for m: Array in MOUTHS:
		Props.cave_vault(b, rng, m)
	add_child(b.instance())
	b = MB.new()
	Props.cave_camp(b, rng, MOUTHS[0])
	# blocks fallen from the wall, half sunk at its foot, thickest beside the mouths
	var stone := Props._g("b7b0a0")
	for k in int(46 * K):
		var x := rng.randf_range(4.0, 44.0) * K
		var z := cliff_z(x) + rng.randf_range(0.15, 1.0) * K
		if _open_view(x, z) == 2 and absf(x - float(MOUTHS[0][0])) < float(MOUTHS[0][1]) - 0.4:
			continue
		if water_dist(x, z) < 0.3:
			continue
		var s := rng.randf_range(0.22, 0.55)
		Props._boulder(b, x, _look_h(x, z) - s * 0.5, z, Vector3(s * 1.15, s * rng.randf_range(1.0, 1.7), s), stone.darkened(rng.randf() * 0.2), rng, 0.6)
	for side: float in [-1.0, 1.0]:   # the door posts of the Great Cave
		for k in 3:
			var x: float = float(MOUTHS[0][0]) + side * (float(MOUTHS[0][1]) + (0.25 + 0.5 * k) * K)
			var s := (0.75 - 0.18 * k) * K
			Props._boulder(b, x, -0.3, cliff_z(x) + (0.35 + 0.25 * k) * K, Vector3(s, s * 1.5, s * 0.9), stone.darkened(0.1 * k), rng, 0.5, 8)
	# the last stumps of the limestone, standing in the meadow
	for k: Array in _knolls:
		for e: Array in [[0.0, 0.0, 0.66, 2.3], [0.62, 0.34, 0.36, 1.2], [-0.4, 0.6, 0.28, 0.8]]:
			b.at(k[0] + e[0] * K, 0.1, k[1] + e[1] * K, rng.randf() * TAU)
			Props.karst(b, rng, e[2] * K, e[3] * K, false)
	b.reset()
	_place(b, rng, "rafflesia", 14.4, 10.4, 1.2)
	_place(b, rng, "rafflesia", 37.6, 10.2, 1.1)
	_place(b, rng, "shrine_stone", 31.6, 10.1, 1.1, PI * 0.25)
	_place(b, rng, "termite_mound", 18.4, 10.6, 1.0, 0.6)
	_place(b, rng, "mushroom_log", 43.4, 10.0, 1.0, 0.5)
	for p: Vector2 in [Vector2(6.4, 22.4), Vector2(20.4, 9.2)]:
		_place(b, rng, "pitcher", p.x, p.y, 1.6, rng.randf() * TAU)
	b.reset()
	_skerries(b, rng, [[16.4, 42.0 + 3.0, 0.5], [17.2, 42.0 + 3.5, 0.3], [41.6, 42.0 + 3.3, 0.44], [5.0, 42.0 + 3.8, 0.4]], Props._g("b0aa9c"))
	_drift_log(b, 27.0, SEA_Z + 2.1 * K)
	add_child(b.instance())
	_birds([[25.0, 12.0, 9.4, 3.6, 0.42], [37.0, 6.0, 10.2, 4.2, -0.34], [12.0, 6.5, 9.8, 3.4, 0.36]], true)
	_mist([[14.0, 7.2, 4.6, 6.0, 1.8], [34.0, 7.6, 4.4, 6.5, 1.9], [43.0, 6.0, 4.2, 5.0, 1.6], [4.0, 6.2, 3.4, 4.6, 1.4]])

# ---------- Sungai Kinabatangan ----------

func _landmarks_kinabatangan() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 318
	var b := MB.new()
	_place(b, rng, "rafflesia", 20.4, 11.0, 1.2)
	_place(b, rng, "shrine_stone", 26.4, 12.6, 1.1, PI * 0.25)
	_place(b, rng, "termite_mound", 3.4, 27.4, 1.0, 0.6)
	_place(b, rng, "mushroom_log", 44.6, 17.4, 1.0, 0.5)
	b.reset()
	# fishing stakes in the slack water, and boats drawn up here and there
	var cane := Props._g("b9a26a")
	for at48: Vector2 in [Vector2(24.4, 6.0), Vector2(17.2, 34.6), Vector2(31.0, 35.8), Vector2(7.0, 21.4)]:
		var at := at48 * K
		if water_dist(at.x, at.y) > -0.4:
			continue
		for k in 6:
			var a := TAU * k / 6.0
			var p := at + Vector2(cos(a), sin(a) * 0.6) * 0.42
			b.cyl(0.012, 0.016, 0.62, p.x, WATER_Y - 0.22, p.y, cane.darkened(rng.randf() * 0.2), MB.BAMBOO, 4)
		b.torus(0.42, 0.008, at.x, WATER_Y + 0.2, at.y, cane, MB.BAMBOO, 10, 3, Vector3.ZERO, TAU, 0.2)
	for p: Array in [[16.6, 16.4, 0.5], [31.4, 21.0, -0.5], [20.6, 32.3, 1.3], [36.4, 27.0, 0.3], [11.8, 36.0, -0.2]]:
		if water_dist(p[0] * K, p[1] * K) > -0.25:
			continue
		_moor(p[0], p[1], p[2])
	b.reset()
	_skerries(b, rng, [[23.0, 42.0 + 3.4, 0.5], [24.0, 42.0 + 3.8, 0.3], [44.0, 42.0 + 3.0, 0.4], [5.0, 42.0 + 3.6, 0.42]], Props._g("80766a"))
	_drift_log(b, 27.6, SEA_Z + 2.4 * K)
	_drift_log(b, 7.4, SEA_Z + 1.6 * K)
	add_child(b.instance())
	_birds([[24.0, 20.0, 7.2, 4.4, 0.4], [9.0, 14.0, 8.0, 3.6, -0.36], [39.0, 30.0, 7.6, 3.8, 0.34], [24.0, 36.0, 6.6, 3.2, -0.42]], true)
	_mist([[6.0, 4.4, 3.0, 6.0, 1.6], [40.0, 4.4, 3.0, 6.5, 1.6], [23.0, 3.6, 5.0, 5.0, 1.4]])

# ---------- Cameron Highlands ----------

func _landmarks_cameron() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 707
	var b := MB.new()
	_place(b, rng, "rafflesia", 44.4, 18.4, 1.1)
	_place(b, rng, "shrine_stone", 43.6, 30.4, 1.1, PI * 0.25)
	_place(b, rng, "mushroom_log", 44.6, 11.4, 1.0, 0.5)
	_place(b, rng, "termite_mound", 45.4, 37.4, 1.0, 0.6)
	b.reset()
	# the pickers' baskets, left at the foot of the rows
	for p: Array in [[11.6, 14.2], [13.2, 27.4], [22.4, 9.6], [38.6, 9.8], [10.4, 38.2]]:
		if tile(int(p[0] * K), int(p[1] * K)) != GRASS:
			continue
		for k in 3:
			var at := Vector2(p[0], p[1]) * K + Vector2(0.22 * k, 0.12 * (k % 2))
			b.cyl(0.085, 0.06, 0.13, at.x, _look_h(at.x, at.y), at.y, Props._g("c4a060").darkened(0.08 * k), MB.WEAVE, 8)
			b.cyl(0.075, 0.075, 0.03, at.x, _look_h(at.x, at.y) + 0.12, at.y, Props._g("4f8a3a"), MB.LEAF, 8)
	_skerries(b, rng, [[12.0, 42.0 + 3.4, 0.45], [12.8, 42.0 + 3.9, 0.28], [41.0, 42.0 + 3.0, 0.4]], Props._g("7d7a72"))
	_drift_log(b, 24.6, SEA_Z + 2.2 * K)
	add_child(b.instance())
	_birds([[8.0, 8.0, 8.2, 3.8, 0.4], [36.0, 6.0, 9.0, 3.4, -0.36], [6.0, 30.0, 7.4, 3.2, 0.34]], false)
	# cloud caught on the hills, and lying in the valley
	_mist([[8.0, 4.6, 4.0, 10.0, 2.6], [21.0, 5.0, 3.6, 11.0, 2.8], [40.0, 4.4, 4.4, 10.0, 2.6], [3.0, 3.8, 18.0, 8.0, 2.4], [3.6, 3.2, 34.0, 8.0, 2.2],
		[30.0, 3.4, 9.0, 9.0, 2.0], [13.0, 2.6, 12.0, 8.0, 1.8], [45.0, 3.0, 24.0, 7.0, 2.2]])

# ---------- Pulau Redang ----------

func _landmarks_redang() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 808
	var b := MB.new()
	var x0: float = _shores[0]
	var x1: float = _shores[1]
	var z0: float = _shores[2]
	# coral gardens in the clear water on every side
	for k in 60:
		var a := rng.randf()
		var x := lerpf(x0 + 3.0 * K, x1 - 3.0 * K, a)
		var z := lerpf(z0 + 3.0 * K, SEA_Z - 3.0 * K, a)
		match k % 4:
			0: x = x0 - rng.randf_range(0.9, 2.6) * K
			1: x = x1 + rng.randf_range(0.9, 2.6) * K
			2: z = z0 - rng.randf_range(0.9, 2.6) * K
			3: z = SEA_Z + rng.randf_range(0.9, 2.4) * K
		if water_dist(x, z) < -0.4:
			b.at(x, _look_h(x, z), z, a * TAU, rng.randf_range(0.7, 1.05))
			Props.coral(b, rng)
	b.reset()
	# granite: great round boulders heaped at two corners of the island, and awash off the others
	var pale := Props._g("cbbda8")
	for c: Array in [[x1 - 1.6 * K, z0 + 1.2 * K, 1.0], [x0 + 1.2 * K, SEA_Z - 1.6 * K, 0.85]]:
		for k in int(9 * K):
			var at := Vector2(c[0], c[1]) + Vector2(rng.randf_range(-2.2, 2.2), rng.randf_range(-2.0, 2.0)) * K
			if shore(at.x, at.y) > 0.9:
				continue   # (not up on the sand, where people walk)
			var sz: float = rng.randf_range(0.34, 0.8) * float(c[2])
			Props._boulder(b, at.x, maxf(_look_h(at.x, at.y), -0.5) - sz * 0.25, at.y, Vector3(sz, sz * rng.randf_range(0.7, 1.0), sz * rng.randf_range(0.8, 1.1)), pale.darkened(rng.randf() * 0.1), rng, 0.0, 9)
			if water_dist(at.x, at.y) < -0.2:
				_foam_disc(at.x, at.y, Vector2(sz, sz) * 3.2, 2, WATER_Y + 0.045)
	var a0: float = x0 / K   # (skerries, placed things and boats at anchor are given for the land of 48 tiles)
	var a1: float = x1 / K
	var c0: float = z0 / K
	_skerries(b, rng, [[a0 - 2.6, c0 + 3.0, 0.5], [a0 - 3.2, c0 + 3.8, 0.3], [a1 + 3.0, 34.0, 0.45], [30.0, 42.0 + 3.6, 0.4], [16.0, c0 - 3.0, 0.42], [16.9, c0 - 3.5, 0.26]], pale.darkened(0.12))
	# turtles come up the beach to lay, and one more swims in
	for p: Array in [[17.4, 42.0 - 1.5, 2.8], [30.6, 42.0 - 1.2, 3.4], [a1 - 1.5, 25.0, 1.4], [a1 - 1.3, 33.0, 1.9], [a0 + 1.4, 20.0, -1.3], [24.0, 42.0 + 1.3, 0.2]]:
		_place(b, rng, "turtle", p[0], p[1], 1.0, p[2])
	b.reset()
	for p: Array in [[a0 - 1.8, 22.0, 0.4], [a1 + 1.9, 16.5, -0.5], [20.0, c0 - 2.2, 1.4], [34.0, 42.0 + 2.4, 1.7]]:
		b.at(p[0] * K, WATER_Y - 0.03, p[1] * K, p[2])
		Props.sampan(b, MB.C("7b5636") if float(p[2]) > 0.0 else MB.C("3f7f8c"))
	b.reset()
	_drift_log(b, 12.0, SEA_Z + 1.8 * K)
	add_child(b.instance())
	_birds([[24.0, 10.0, 7.6, 4.0, 0.4], [10.0, 26.0, 8.4, 3.4, -0.36], [38.0, 30.0, 7.8, 3.6, 0.34]], false)

# ---------- Tasik Chini ----------

func _landmarks_chini() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 909
	var b := MB.new()
	_place(b, rng, "rafflesia", 4.4, 16.4, 1.15)
	_place(b, rng, "shrine_stone", 26.4, 11.4, 1.1, PI * 0.25)
	_place(b, rng, "termite_mound", 46.4, 21.4, 1.0, 0.6)
	_place(b, rng, "mushroom_log", 4.6, 30.4, 1.0, 0.5)
	b.reset()
	# the naga of the lake: they say the mossy rocks in the middle are its back
	var hide := Props._g("5f6a55")
	var spine := [Vector3(29.2, 18.4, 0.34), Vector3(30.0, 18.9, 0.5), Vector3(30.9, 19.1, 0.58), Vector3(31.8, 18.9, 0.5), Vector3(32.6, 18.3, 0.4), Vector3(33.3, 17.6, 0.3), Vector3(33.8, 16.9, 0.2)]
	for k in spine.size():
		var p: Vector3 = spine[k] * K   # (the naga is as much larger as its lake)
		Props._boulder(b, p.x, WATER_Y - 0.3, p.y, Vector3(p.z, 0.36 + p.z * 1.05, p.z * 0.72), hide.darkened(0.06 * (k % 2)), rng, 0.7, 8)
	Props._boulder(b, 28.3 * K, WATER_Y - 0.3, 17.7 * K, Vector3(0.34, 0.74, 0.46) * K, hide, rng, 0.5, 8)   # and that one its head
	# fishing stakes off the shore, and dugouts on the water
	var cane := Props._g("b9a26a")
	for at48: Vector2 in [Vector2(27.0, 21.6), Vector2(35.6, 21.4), Vector2(37.6, 27.4), Vector2(25.4, 26.0)]:
		var at := at48 * K
		if water_dist(at.x, at.y) > -0.5:
			continue
		for k in 6:
			var a := TAU * k / 6.0
			var p := at + Vector2(cos(a), sin(a) * 0.6) * 0.42
			b.cyl(0.012, 0.016, 0.62, p.x, WATER_Y - 0.22, p.y, cane.darkened(rng.randf() * 0.2), MB.BAMBOO, 4)
		b.torus(0.42, 0.008, at.x, WATER_Y + 0.2, at.y, cane, MB.BAMBOO, 10, 3, Vector3.ZERO, TAU, 0.2)
	for p: Array in [[26.6, 18.6, 0.5], [34.6, 23.6, -0.5], [36.0, 28.2, 1.3], [31.0, 23.4, 0.3], [24.4, 23.6, -0.2]]:
		if water_dist(p[0] * K, p[1] * K) > -0.3:
			continue
		b.at(p[0] * K, WATER_Y - 0.03, p[1] * K, p[2])
		Props.sampan(b, MB.C("7b5636") if float(p[2]) > 0.0 else MB.C("5f7f86"))
	b.reset()
	_skerries(b, rng, [[14.0, 42.0 + 3.4, 0.45], [14.9, 42.0 + 3.8, 0.28], [43.0, 42.0 + 3.2, 0.4]], Props._g("80766a"))
	_drift_log(b, 22.6, SEA_Z + 2.2 * K)
	add_child(b.instance())
	_birds([[31.0, 20.0, 7.4, 4.6, 0.4], [10.0, 10.0, 8.4, 3.4, -0.36], [38.0, 34.0, 7.6, 3.4, 0.34]], true)
	_mist([[8.0, 4.4, 3.0, 7.0, 1.8], [30.0, 4.2, 3.4, 8.0, 1.6], [3.0, 3.6, 20.0, 5.0, 1.6]])

# ---------- Lembah Bujang ----------

func _landmarks_bujang() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 1010
	var b := MB.new()
	var ruins: Array = _s["ruins"]
	for k in ruins.size():
		var r: Array = ruins[k]
		b.at(r[0] + r[2] * 0.5, _look_h(r[0] + r[2] * 0.5, r[1] + r[3] * 0.5) - 0.02, r[1] + r[3] * 0.5, 0.0 if k != 1 else PI * 0.5)
		Props.candi(b, rng, r[2] - 0.5, r[3] - 0.5, k == 0)
	b.reset()
	_place(b, rng, "rafflesia", 44.4, 20.4, 1.1)
	_place(b, rng, "shrine_stone", 12.4, 12.4, 1.1, PI * 0.25)
	_place(b, rng, "termite_mound", 45.4, 33.4, 1.0, 0.6)
	_place(b, rng, "mushroom_log", 44.6, 8.4, 1.0, 0.5)
	b.reset()
	_skerries(b, rng, [[12.0, 42.0 + 3.4, 0.45], [12.9, 42.0 + 3.8, 0.28], [28.0, 42.0 + 3.6, 0.4], [45.0, 42.0 + 2.8, 0.36]], Props._g("80766a"))
	_drift_log(b, 20.6, SEA_Z + 2.2 * K)
	add_child(b.instance())
	_birds([[6.0, 6.0, 10.4, 4.2, 0.36], [24.0, 22.0, 7.4, 4.4, -0.4], [42.0, 20.0, 7.6, 3.4, 0.34]], false)
	_mist([[4.0, 6.4, 3.0, 8.0, 2.0], [9.0, 5.4, 6.0, 6.0, 1.6]])

# ---------- birds ----------

var _moorings: Array[MeshInstance3D] = []
var _berths: Array[Transform3D] = []
var _swell := 0.0
var _hulls := {}

func _moor(x: float, z: float, heading: float) -> void:
	x *= K   # (the callers give positions on the land of 48 tiles)
	z *= K
	var paint := "7b5636" if heading > 0.0 else "5f7f86"
	if not _hulls.has(paint):
		var hull := MB.new()
		Props.sampan(hull, MB.C(paint))
		_hulls[paint] = hull.build()
	var boat := MeshInstance3D.new()
	boat.mesh = _hulls[paint]
	boat.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	boat.transform = Transform3D(Basis(Vector3.UP, heading), Vector3(x, WATER_Y - 0.03, z))
	add_child(boat)
	_moorings.append(boat)
	snags.append(Vector3(x, z, 0.4))
	_berths.append(boat.transform)

## Gentle heave and roll, with the bow lagging the crest. One clock for the anchorage.
static func moored_pose(t: float, berth: Transform3D) -> Transform3D:
	var z := berth.origin.z
	var wave := t * 1.62 + z * 0.7
	var cross_wave := t * 2.29 - z * 0.38
	var lift := 0.012 * sin(wave) + 0.004 * sin(cross_wave)
	var tilt := Vector3(0.022 * cos(wave), 0.025 * sin(wave * 0.5), 0.048 * cos(cross_wave))
	return berth * Transform3D(Basis.from_euler(tilt), Vector3(0, lift, 0))

var _wheels: Array = []   # [pivot, turning speed, flight height]
## Birds riding the air in circles. Each is [x, z, height, radius, speed].
func _birds(list: Array, hornbill: bool) -> void:
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/fx_wing.gdshader")
	mat.set_shader_parameter("soaring", true)
	var mesh := Flight.mesh(Flight.Species.HORNBILL if hornbill else Flight.Species.KITE, 0.66, mat)
	for e: Array in list:
		var pivot := Node3D.new()
		pivot.position = Vector3(e[0] * K, e[2], e[1] * K)   # (given for the land of 48 tiles)
		pivot.rotation.y = float(e[0]) * 1.7
		var mi := MeshInstance3D.new()
		mi.mesh = mesh
		mi.extra_cull_margin = 0.5   # room for the raised wingtips
		mi.position = Vector3(e[3], 0, 0)
		# nose along the circle, banked into the turn
		mi.rotation = Vector3(0, PI, -0.35) if float(e[4]) > 0.0 else Vector3(0, 0, 0.35)
		mi.scale = Vector3.ONE * 1.25
		pivot.add_child(mi)
		add_child(pivot)
		_wheels.append([pivot, e[4], e[2]])

func _process(dt: float) -> void:
	if _pick_stale:
		_pick_stale = false
		for nm: String in _pick_args.keys():
			if nm == "mark":
				show_marks(_mark_list)
			else:
				_pick_out.callv(_pick_args[nm])
	var cam := get_viewport().get_camera_3d()
	if cam != null and not _litter.is_empty():
		var vs := get_viewport().get_visible_rect().size
		var zoom := cam.size / maxf(1.0, vs.y / maxf(1.0, vs.x))
		var far := zoom > (FAR - 1.0 if _far else FAR + 1.0)
		var threshold := 12.0 if Prefs.low else 22.0
		var small_far := zoom > threshold + (-1.0 if _small_far else 1.0)
		var near := zoom < (5.5 if Prefs.low else NEAR) + (0.5 if _near else -0.5)
		var broad := Prefs.low and zoom > 7.0 + (-0.5 if _broad else 0.5)
		if Eyes.on:   # (each plant by its own distance: eye_woods)
			far = false
			small_far = false
			near = false
			broad = Prefs.low
			eye_woods()
		if far != _far or small_far != _small_far or near != _near or broad != _broad:
			_broad = broad
			_small_far = small_far
			_near = near
			_far = far
			get_viewport().mesh_lod_threshold = 3.0 if far else 1.0   # people wear their simplest meshes from here
			_wide_view()
			for mm: MultiMesh in _woods:
				_dress(mm)
			_redress_picked()
		turf.seen_from(zoom)
		var litter := zoom < LITTER_FAR
		if litter != _litter[0].visible:
			for mi in _litter:
				mi.visible = litter
	_mend_wide(dt)
	if cam != null:
		var size := get_viewport().get_visible_rect().size
		still.tick(self, cam, cam.size / maxf(1.0, size.y / maxf(1.0, size.x)), dt)
	if not _moorings.is_empty():
		_swell += dt
		for i in _moorings.size():
			_moorings[i].transform = moored_pose(_swell, _berths[i])
	if _banks_at != CamRig.spin:
		_turn_banks()
	if Gorge.on:
		Gorge.swing(dt, get_viewport().get_camera_3d())
	for w: Array in _wheels:
		var pivot := w[0] as Node3D
		pivot.rotation.y += float(w[1]) * dt
		pivot.position.y = float(w[2]) + 0.26 * sin(pivot.rotation.y * 2.0)

## The slab as a museum piece: stones and roots showing in the cut faces, and a rosewood stand with a brass line.
func _build_slab_dressing() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var b := MB.new()
	for k in int(N * 1.4):
		var on_x := k % 2 == 0
		var u := rng.randf_range(0.5, N - 0.5)
		var y := rng.randf_range(-3.1, -0.9)
		var s := rng.randf_range(0.08, 0.26)
		var col := Props._g("8d8272").lerp(Props._g("6b665f"), rng.randf()).lerp(Props._g("a06a48"), rng.randf() * 0.4)
		if on_x and Gorge.dist(N, u) < 0.5:
			continue   # (a gorge opens here)
		b.at(N if on_x else u, y, u if on_x else N)
		Props._boulder(b, 0, 0, 0, Vector3(s * 0.35 if on_x else s * 1.3, s * 1.3, s * 1.3 if on_x else s * 0.35), col, rng, 0.0, 6)
	b.reset()
	# roots reaching down through the soil under grass and jungle
	var big := N / 2      # the first ones are tree roots, under the forest in the north; the others hang from the turf
	for k in big + N / 3:
		var z := rng.randf_range(0.2, N * 0.21) if k < big else rng.randf_range(N * 0.21, SEA_Z - 2.0)
		var ln := rng.randf_range(0.6, 1.7) if k < big else rng.randf_range(0.25, 0.6)
		if site_id > 0 and water_dist(N - 0.1, z) < 0.5:
			continue   # sea on this side
		if Gorge.dist(N, z) < 0.6:
			continue   # nor where a gorge opens
		var pts := PackedVector3Array()
		var drift := rng.randf_range(-0.35, 0.35)
		for q in 5:
			var t := q / 4.0
			pts.append(Vector3(N + 0.012 + 0.03 * sin(t * 7.0 + k), -0.08 - ln * t, z + drift * t + sin(t * 6.0 + k) * 0.08))
		b.tube(pts, rng.randf_range(0.03, 0.06) if k < big else 0.022, Props._g("8a6a48").darkened(rng.randf() * 0.25), MB.BARK, 4, 0.006, 0.4, false)
		if k < big:
			b.tube(PackedVector3Array([pts[2], pts[2] + Vector3(0.01, -0.22, 0.2 * signf(drift)), pts[2] + Vector3(0, -0.4, 0.26 * signf(drift))]), 0.018, Props._g("8a6a48"), MB.BARK, 3, 0.005, 0.4, false)
	# a forgotten blue-and-white jar and some coins, waiting for an archaeologist
	b.lathe(PackedVector2Array([Vector2(0.1, 0), Vector2(0.2, 0.14), Vector2(0.19, 0.28), Vector2(0.08, 0.38), Vector2(0.11, 0.44)]), N - 0.05, -1.5, N * 0.46, Props._g("4f7fc0"), MB.GLAZE, 10, Vector3(0.5, 0, -0.3))
	b.torus(0.197, 0.012, N - 0.01, -1.3, N * 0.46 + 0.12, Props._g("eef2ee"), MB.GLAZE, 12, 4, Vector3(0.5, 0, -0.3))
	for k in 4:
		b.cyl(0.045, 0.045, 0.014, N + 0.012, -1.62 - 0.03 * (k % 2), N * 0.46 + 0.35 + k * 0.1, Props._g("e0b040"), MB.GOLD, 7, Vector3(0.3, 0, -1.3))
	if Gorge.on:   # these mountains stand in cloud, not on a table
		_stand = b.instance()
		add_child(_stand)
		return
	# stand
	var rose := Props._g("4a3024")
	var c := N * 0.5
	var foot := Gorge.slab
	b.box(N + 1.0, 0.2, N + 1.0, c, foot - 0.2, c, rose.lightened(0.06), MB.COL)
	b.box(N + 0.9, 0.08, N + 0.9, c, foot - 0.28, c, Props._g("e0ac48"), MB.GOLD)
	b.box(N + 1.3, 0.32, N + 1.3, c, foot - 0.6, c, rose, MB.COL)
	_stand = b.instance()
	add_child(_stand)

## The land goes on beyond its edge (Outland): there is no cut side to be seen any more.
func take_stand_away() -> void:
	if _stand != null:
		_stand.queue_free()
		_stand = null
	if _cut != null:
		_cut.queue_free()
		_cut = null

## Hide or restore the grass tufts on a tile (used when something is built or removed there).
func set_tufts(i: int, j: int, on: bool) -> void:
	var key := j * N + i
	if _opened.has(key):
		return   # cleared for good: nothing grows here to hide or bring back
	if _cleared.has(key):   # a road covers the stumps; the trees stay down either way
		if on:
			_paved.erase(key)
		else:
			_paved[key] = true
		_show_clearings()
		return
	if on:   # stand
		_hidden.erase(key)
	else:
		_hidden[key] = true
	if tufts.has(key):
		_scale_plants(key, 1.0 if on else 0.0)

func _scale_plants(key: int, k: float) -> void:
	if _pick_keys.has(key):
		_pick_stale = true   # (its line is drawn again in _process)
	if _opened.has(key):
		k = 0.0   # cleared for good
	for e: Array in tufts.get(key, []):   # (deep in the forest some tiles have nothing of their own)
		var mm: MultiMesh = e[0]
		var xf: Transform3D = e[2]
		var s := 0.0 if _aside.has(e) else k   # stand
		_plants.move(mm, e[1], xf if s == 1.0 else Transform3D(xf.basis.scaled(Vector3(s, s, s)), xf.origin))
	# Switch once during regrowth, keeping the map independent of the animation and LOD.
	if look:
		look.set_canopy(key, _canopy_height(key) if k >= 0.5 else 0.0)

func _canopy_height(key: int) -> float:
	var height := 0.0
	for bar: Array in _bars.get(key, []):
		var e: Array = bar[2]
		if _names[e[0]] in SCREENS and not _aside.has(e):
			var xf: Transform3D = e[2]
			height = maxf(height, xf.origin.y + xf.basis.y.length() * high(e[0]))
	return height

# ---------- what stands in people's way ----------   (stand)

const TIMBER := ["rain", "rain2", "tall", "canopy", "palm"]     # kinds with a trunk for the axe
## Kinds one walks round. The rest (ferns, grass, reeds, litter) are waded through.
const BLOCKS := ["rain", "rain2", "tall", "canopy", "palm", "banana", "bamboo", "nipah", "mangrove", "rock", "bush", "flower", "pitcher", "pandan", "driftwood"]
var _girth := {}          # mesh -> how far that plant reaches from its root at the height of a body (Bodies)
var _bars := {}           # tile index -> [[place, radius, entry of tufts], ...]
var _hidden := {}         # tile index -> true while its plants are taken away under something built
var _aside := {}          # entry of a plant of a neighbouring tile that reaches into something built -> how many buildings it is in the way of
var _timber := {}         # tile index -> where its trunk stands

## Does a tree, a palm or a clump of banana or bamboo stand on a tile (and not hidden under something built)?
func tall_plant(i: int, j: int) -> bool:
	var key := j * N + i
	if _hidden.has(key):
		return false
	for bar: Array in _bars.get(key, []):
		var e: Array = bar[2]
		if not _aside.has(e) and str(_names.get(e[0], "")) in SCREENS:
			return true
	return false

const SCREENS := ["rain", "rain2", "tall", "canopy", "palm", "banana", "bamboo", "nipah", "mangrove"]   # kinds that hide what is behind them

func _index_plants() -> void:
	for key: int in tufts:
		for e: Array in tufts[key]:
			var mm: MultiMesh = e[0]
			var kind: String = _names[mm]
			if not (kind in BLOCKS):
				continue
			var g: Array = _girth[_woods[mm][0]]
			var xf: Transform3D = e[2]
			var k := xf.basis.get_scale().x
			var c := xf * Vector3(g[0].x, 0, g[0].y)
			if not _bars.has(key):
				_bars[key] = []
			(_bars[key] as Array).append([Vector2(c.x, c.z), float(g[1]) * k, e])
			if kind in TIMBER and xf.origin.y < 0.6:
				_timber[key] = [Vector2(c.x, c.z), float(g[2]) * k, g[3], xf, e]   # (e: the tree itself, for Felling)
		look.set_canopy(key, _canopy_height(key))

## How a plant stands in the way of a body: [its middle, its reach from there, the reach at the height of the axe].
static func _measure(m: Mesh, kind: String) -> Array:
	# Read the surface and walk its edges once for all three height cuts.
	const HEIGHTS := [0.12, 0.22, 0.4]
	var cut := [PackedVector2Array(), PackedVector2Array(), PackedVector2Array()]
	for q in m.get_surface_count():
		if kind in TIMBER and m.surface_get_material(q) == MB.mat_leaf:
			continue
		var arr := m.surface_get_arrays(q)
		var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var ix := PackedInt32Array()
		if arr[Mesh.ARRAY_INDEX] != null:
			ix = arr[Mesh.ARRAY_INDEX]
		for n in range(0, ix.size() if not ix.is_empty() else v.size(), 3):
			for e in 3:
				var a := v[ix[n + e]] if not ix.is_empty() else v[n + e]
				var b := v[ix[n + (e + 1) % 3]] if not ix.is_empty() else v[n + (e + 1) % 3]
				if minf(a.y, b.y) >= HEIGHTS[-1] or maxf(a.y, b.y) < HEIGHTS[0]:
					continue
				for k in HEIGHTS.size():
					var h: float = HEIGHTS[k]
					if (a.y < h) != (b.y < h):
						var p := a.lerp(b, (h - a.y) / (b.y - a.y))
						cut[k].append(Vector2(p.x, p.z))
	var mid := Vector2.ZERO
	var at: PackedVector2Array = cut[1] if not (cut[1] as PackedVector2Array).is_empty() else cut[0]
	for p in at:
		mid += p / at.size()
	var round_ := PackedFloat32Array()   # its outline at the height of the axe, by direction
	round_.resize(24)
	for p in at:
		var n := posmod(int(round((p - mid).angle() / TAU * 24.0)), 24)
		round_[n] = maxf(round_[n], p.distance_to(mid))
	for n in 24:
		if round_[n] == 0.0:
			round_[n] = minf(maxf(round_[(n + 23) % 24], 0.05), 0.12)
	var out := [mid, 0.08, 0.08, round_]
	for n in 3:
		var far := PackedFloat32Array()
		for p: Vector2 in cut[n]:
			far.append(p.distance_to(mid))
		if far.is_empty():
			continue
		far.sort()
		var r := far[-1] if kind in TIMBER or kind == "rock" else far[int(far.size() * 0.8)]
		out[1] = maxf(out[1], minf(r, 0.45))
		if n == 1:
			out[2] = r
	return out

## Is there a trunk to fell on this tile? (At the edge of the forest every other tile has only undergrowth.)
func has_trunk(i: int, j: int) -> bool:
	return _timber.has(j * N + i) and is_tree(i, j)

## [where it stands, how thick it is where the axe goes in]
func trunk(i: int, j: int) -> Array:
	return _timber.get(j * N + i, [Vector2(i + 0.5, j + 0.5), 0.15])

## How far from the middle of the trunk to stand in direction d so that an axe of that length bites into it, and the body is clear of its roots.
func trunk_reach(i: int, j: int, d: Vector2, axe: float, body: float) -> float:
	var e: Array = _timber[j * N + i]
	var l := (e[3] as Transform3D).basis.inverse() * Vector3(d.x, 0, d.y)
	var k := (e[3] as Transform3D).basis.get_scale().x
	var n := int(round(Vector2(l.x, l.z).angle() / TAU * 24.0))
	var r: float = e[2][posmod(n, 24)] * k + axe
	for q in [-3, -2, -1, 1, 2, 3]:
		r = maxf(r, e[2][posmod(n + q, 24)] * k * cos(q * TAU / 24.0) + body)
	return r

## What a feast has set down on the open ground for a while, a pot on its fire or a pattern of powder: people go round
## it as round a stone. [place, radius, whose]: Staged.Tale puts them in and takes them out.
var laid: Array = []

## Is this close to one of them? No place for a game or a stool then: those at the feast stand here.
func by_laid(p: Vector2, r: float) -> bool:
	for e: Array in laid:
		if (e[0] as Vector2).distance_to(p) < r + float(e[1]):
			return true
	return false

## Does the straight way from one point to another lead over one of them?
func over_laid(from: Vector2, to: Vector2) -> bool:
	for e: Array in laid:
		if Geometry2D.get_closest_point_to_segment(e[0], from, to).distance_to(e[0]) < float(e[1]):
			return true
	return false

## Trunks, stones and bushes that stand within `r` of a point: [[place, radius, entry], ...].
func bars(p: Vector2, r: float) -> Array:
	if clear_at(p, r):
		return []
	return _bars_at(p, r)

## Nothing there: the same as bars(p, r).is_empty(), without making a list of it.
func clear_at(p: Vector2, r: float) -> bool:
	for e: Array in laid:
		if (e[0] as Vector2).distance_to(p) < r + float(e[1]):
			return false
	var i0 := maxi(0, floori(p.x - r - 0.5))
	var i1 := mini(N - 1, floori(p.x + r + 0.5))
	for j in range(floori(p.y - r - 0.5), floori(p.y + r + 0.5) + 1):
		for key in range(j * N + i0, j * N + i1 + 1):
			if _cleared.has(key):
				if not _paved.has(key) and _stump(key).distance_to(p) < r + 0.24:
					return false
			elif _bars.has(key) and not _hidden.has(key) and not _opened.has(key):
				for e: Array in _bars[key]:
					if (e[0] as Vector2).distance_to(p) < r + float(e[1]) and not _aside.has(e[2]):
						return false
	return true

func _bars_at(p: Vector2, r: float) -> Array:
	var out: Array = []
	for e: Array in laid:
		if (e[0] as Vector2).distance_to(p) < r + float(e[1]):
			out.append(e)
	for j in range(floori(p.y - r - 0.5), floori(p.y + r + 0.5) + 1):
		for i in range(floori(p.x - r - 0.5), floori(p.x + r + 0.5) + 1):
			var key := j * N + i
			if i < 0 or i >= N:
				continue
			if _cleared.has(key) and not _paved.has(key):
				var st := _stump(key)
				if st.distance_to(p) < r + 0.24:
					out.append([st, 0.24, key])
				continue
			if not _bars.has(key) or _hidden.has(key) or _cleared.has(key) or _opened.has(key):
				continue
			for e: Array in _bars[key]:
				if (e[0] as Vector2).distance_to(p) < r + float(e[1]) and not _aside.has(e[2]):
					out.append(e)
	return out

func _stump(key: int) -> Vector2:
	@warning_ignore("integer_division")
	var mid := Vector2(key % N + 0.5, key / N + 0.5)
	return _timber[key][0] if _timber.has(key) else mid   # where the trunk stood: the tree comes off its own stump

## Tiles whose tree is still on its stump though the game has felled it (Felling: the trunk has not yet left the notch).
## Their stump and bare earth are shown when it has.
var _falling := {}
const STUMP := Vector3(-0.12, 0, -0.14)   # the big stump within the stumps' mesh (Props.stumps)

## The nearest place to `p` where nobody stands in a stone, a bush, a trunk or the water.
func clear_of(p: Vector2, body := 0.13) -> Vector2:
	if clear_at(p, body):
		return p
	var q := p
	for k in 5:
		var on := bars(q, body)
		if on.is_empty():
			break
		for e: Array in on:
			var d: Vector2 = q - e[0]
			var l := d.length()
			var need: float = e[1] + body + 0.01
			if l < need:
				q += (d / l if l > 0.01 else Vector2(0.6, 0.8)) * (need - l)
	return q if water_dist(q.x, q.y) > 0.05 or water_dist(p.x, p.y) < 0.05 else p

func _on_deck(p: Vector2, out := 0.2) -> bool:
	for e: Array in _decks:
		if absf(p.y - e[2]) < 0.45 + out * 0.4 and p.x > e[0] - out and p.x < e[1] + out:
			return true
	return Gorge.on and Gorge.deck_at(p.x, p.y, out) != null

## A path that goes round what stands in the way.
func bend(from: Vector2, path: PackedVector2Array, body := 0.15) -> PackedVector2Array:
	var was := PackedVector2Array()
	for n in path.size():
		var b := path[n]
		if n < path.size() - 1 and not _on_deck(b):
			b = clear_of(b, body)
			if by_water(b.x, b.y, 0.2):   # along the shore: the dry side of the lane
				b = b.lerp(Vector2(floorf(b.x) + 0.5, floorf(b.y) + 0.5), 0.8)
		was.append(b)
	for turn in 3:
		var out := PackedVector2Array()
		var a := from
		for b in was:
			var e := _in_way(a, b, body)
			if not e.is_empty():
				var d := (b - a).normalized()
				var side := Vector2(-d.y, d.x)
				var off: float = ((e[0] as Vector2) - a).dot(side)
				var w: Vector2 = e[0] - side * (1.0 if off >= 0.0 else -1.0) * (float(e[1]) + body + 0.03)
				if not clear_at(w, body - 0.02) or not _dry(w):   # no room on this side: the other one
					var o: Vector2 = e[0] + side * (1.0 if off >= 0.0 else -1.0) * (float(e[1]) + body + 0.03)
					w = o if clear_at(o, body - 0.02) and _dry(o) else clear_of(w, body)
				if _dry(w):
					out.append(w)
			out.append(b)
			a = b
		if out.size() == was.size():
			break
		was = out
	return was

func _dry(p: Vector2) -> bool:
	return walkable(floori(p.x), floori(p.y)) and water_dist(p.x, p.y) > 0.1

## The first thing one would walk into between two points.
func _in_way(a: Vector2, b: Vector2, body: float) -> Array:
	var d := b - a
	var ln := d.length()
	if ln < 0.05 or ln > 60.0:
		return []
	d /= ln
	var side := Vector2(-d.y, d.x)
	var s := 0.0
	while true:
		var first: Array = []
		var t0 := 1e9
		for e: Array in bars(a + d * minf(s, ln), body + 0.3):
			var o: Vector2 = e[0] - a
			var t := o.dot(d)
			if t > 0.03 and t < ln - 0.03 and absf(o.dot(side)) < float(e[1]) + body - 0.02 and t < t0 and not _on_deck(e[0]):
				t0 = t
				first = e
		if not first.is_empty():
			return first
		if s >= ln:
			return []
		s += 0.6
	return []

## Plants of the tiles round about whose stones, leaves or stems reach into something built go away with it, and come back.
func clear_round(r: Rect2, on: bool) -> void:
	for j in range(floori(r.position.y) - 1, ceili(r.end.y) + 1):
		for i in range(floori(r.position.x) - 1, ceili(r.end.x) + 1):
			if r.has_point(Vector2(i + 0.5, j + 0.5)):
				continue
			for e: Array in _bars.get(j * N + i, []):
				var at: Vector2 = e[0]
				if at.distance_to(at.clamp(r.position, r.end)) > float(e[1]) * 0.6:
					continue
				_put_aside(e[2], -1 if on else 1)
				var key := j * N + i
				if not _hidden.has(key) and not _cleared.has(key) and not _opened.has(key):
					_scale_plants(key, 1.0)

## Something is spread on the ground here (Turf.spread: its middle, half its size, how it is turned): the low plants that would come
## through it go, and come back when it is taken away.
func mown(at: Vector2, half: Vector2, rot: float, down: bool) -> void:
	var r := half.length() + 0.45
	for j in range(maxi(0, floori(at.y - r)), mini(N - 1, floori(at.y + r)) + 1):
		for i in range(maxi(0, floori(at.x - r)), mini(N - 1, floori(at.x + r)) + 1):
			var key := j * N + i
			var any := false
			for e: Array in tufts.get(key, []):
				var xf: Transform3D = e[2]
				var o := (Vector2(xf.origin.x, xf.origin.z) - at).rotated(rot)
				if not str(_names.get(e[0], "")) in MOWN:
					continue
				var wide := 0.12   # how far its leaves reach
				if _woods.has(e[0]) and _girth.has(_woods[e[0]][0]):
					wide = maxf(wide, float(_girth[_woods[e[0]][0]][1]) * xf.basis.x.length() * 0.8)
				if absf(o.x) > half.x + wide or absf(o.y) > half.y + wide:
					continue
				_put_aside(e, 1 if down else -1)
				any = true
			if any and not _hidden.has(key) and not _cleared.has(key) and not _opened.has(key):
				_scale_plants(key, 1.0)

func _put_aside(e: Array, by: int) -> void:
	var now := int(_aside.get(e, 0)) + by
	if now <= 0:
		_aside.erase(e)
	else:
		_aside[e] = now

# ---------- felling, regrowth and ore ----------

## A tile with standing trees that may be felled (never the rim of the map, landmarks or bridge approaches).
func is_tree(i: int, j: int) -> bool:
	return tile(i, j) == JUNGLE and _fellable.has(j * N + i)

## A jungle tile whose trees have been felled.
func is_cleared(i: int, j: int) -> bool:
	return tile(i, j) == CLEARED

## Jungle, standing or felled, that the player may have cleared for good.
func can_open(i: int, j: int) -> bool:
	if i < 0 or j < 0 or i >= N or j >= N:
		return false
	var key := j * N + i
	return tiles[key] == JUNGLE and _fellable.has(key) and not _ore.has(key)

## Does something tall stand on this tile of jungle, as the player sees it? Not where the woodcutters have been, nor
## where only undergrowth is (at the forest's edge), nor where the tree has made way for a house beside it.
func standing(i: int, j: int) -> bool:
	if not is_tree(i, j):
		return false
	for e: Array in tile_plants(j * N + i):
		if str(_names.get(e[0], "")) in SCREENS:
			return true
	return false

## Turns a tile of jungle (standing or felled) into open meadow for good. False if it cannot be.
func open_land(i: int, j: int, show := true) -> bool:
	if not can_open(i, j):
		return false
	var key := j * N + i
	_stop_regrowth(key)
	_cleared.erase(key)
	_paved.erase(key)
	_scale_plants(key, 0.0)
	_opened[key] = true
	tiles[key] = GRASS
	turn(key)
	if show:
		_show_clearings()
		_repaint([key])
	return true

## The land cleared for good, as tile numbers (row * N + column), for the save.
func opened_tiles() -> Array:
	return _opened.keys()

## Makes exactly these tiles the land cleared for good, at once (none: the jungle stands as it did at first).
func set_opened(list: Array) -> void:
	var was: Array = _opened.keys()
	_opened.clear()
	for key: int in was:
		tiles[key] = JUNGLE
		turn(key)
		if not _hidden.has(key) and not _cleared.has(key):
			_scale_plants(key, 1.0)
	for key: Variant in list:
		@warning_ignore("integer_division")
		open_land(int(key) % N, int(key) / N, false)
	_show_clearings()
	_repaint(was + _opened.keys())

# ---------- picking out trees ----------
# While the player is choosing land (the tool in hand) a marked tile shows on its trees, not on the ground: each gets a warm
# line round its shape, as far as nothing nearer covers it (shaders/mark_fill.gdshader, mark_rim.gdshader). The tool's own
# cursor is the same in another colour. Only a tile with nothing growing on it of its own still gets a wash on the ground.
# Once the tool is put away none of that is left: small pegs with a strip of red cloth stand round the land that waits for
# the woodcutters, and nothing at all while one watches or walks, or takes a picture (show_pegs, asked by Outline).

const MARK_TINT := Color(1.0, 0.62, 0.16)
var _marks_bold := false     # the player is marking: the crowns are washed and lined
var _mark_list: Array = []   # the tiles marked for clearing (Vector2i)
var _pegs: MultiMeshInstance3D
var _pegs_shown := true
var _picked := {}            # "mark" / "hover" -> {MultiMesh of the wood -> [its MultiMesh here, the nodes that draw it]}
var _pick_mats := {}         # "mark" / "hover" -> [the material of the wash, those of the line (one to each side)]
var _crowns := {}            # tile index -> [[middle on the ground, reach, top, foot], ...] of its tall plants
var _pick_args := {}         # "mark" / "hover" -> what _pick_out was last asked, to ask it again when plants come and go
var _pick_keys := {}         # tile index -> true: picked out at the moment
var _pick_stale := false     # a plant of such a tile has come or gone (something built beside it, say)
const RIM_SIDES := 6

## The plants that stand for a tile when it is picked out: its tall ones, or else whatever grows there but litter.
func tile_plants(key: int) -> Array:
	var tall: Array = []
	var low: Array = []
	if _hidden.has(key) or _cleared.has(key) or _opened.has(key):
		return tall
	for e: Array in tufts.get(key, []):
		if _aside.has(e):
			continue
		var kind := str(_names.get(e[0], ""))
		if kind in SCREENS:
			tall.append(e)
		elif not (kind in LITTER):
			low.append(e)
	return tall if not tall.is_empty() else low

## The materials that pick plants out under `name`: stencil number `ref`, drawn at `order` among the see-through.
func _pick_materials(name: String, ref: int, order: int) -> Array:
	if not _pick_mats.has(name):
		var mats: Array = []
		var both: Array[Shader] = []   # (one for all sides of the line: the graphics driver makes a program for each shader)
		for path: String in ["res://shaders/mark_fill.gdshader", "res://shaders/mark_rim.gdshader"]:
			var sh: Shader = load(path)
			if ref != 1:
				var base := sh
				sh = Shader.new()
				sh.code = base.code.replace("compare_not_equal, 1;", "compare_not_equal, %d;" % ref)
			both.append(sh)
		for k in RIM_SIDES + 1:
			var m := ShaderMaterial.new()
			m.shader = both[mini(k, 1)]
			m.set_shader_parameter("leaves", Crowns.sheet())
			m.render_priority = order + (0 if k == 0 else 1)   # the line after the wash it is drawn round
			mats.append(m)
		_pick_mats[name] = mats
	return _pick_mats[name]

## Draws the plants of these tiles (Vector2i) picked out under `name`; returns the tiles that have none to show.
func _pick_out(name: String, list: Array, wash: Color, line: Color, ref: int, order: int) -> Array:
	var mats := _pick_materials(name, ref, order)
	_pick_args[name] = [name, list.duplicate(), wash, line, ref, order]
	_pick_keys.clear()
	for nm: String in _pick_args:
		for t: Vector2i in _pick_args[nm][1]:
			_pick_keys[t.y * N + t.x] = true
	if not _picked.has(name):
		_picked[name] = {}
	var sets: Dictionary = _picked[name]
	var by := {}             # MultiMesh of the wood -> transforms
	var bare: Array = []
	for t: Vector2i in list:
		var es := tile_plants(t.y * N + t.x)
		if es.is_empty():
			bare.append(t)
		for e: Array in es:
			var src: MultiMesh = e[0]
			if not by.has(src):
				by[src] = []
			(by[src] as Array).append(_plants.plant_transform(src, e[1]))
	# Every side of the line draws the plants once more (some 600 triangles a tile): a wide stretch of marked
	# jungle, and a weak machine, get the line from four sides instead of six.
	var sides := 4 if Prefs.low or list.size() > 60 else RIM_SIDES
	for k in mats.size():
		var m: ShaderMaterial = mats[k]
		m.set_shader_parameter("tint", wash if k == 0 else line)
		if k > 0:
			var a := (k - 1) * TAU / sides + (PI * 0.25 if sides == 4 else 0.26)
			m.set_shader_parameter("aside", Vector2(cos(a), sin(a)))
	for src: MultiMesh in by:
		if not sets.has(src):
			var mm := MultiMesh.new()
			mm.transform_format = MultiMesh.TRANSFORM_3D
			var nodes: Array = []
			for m: ShaderMaterial in mats:
				var mi := MultiMeshInstance3D.new()
				mi.multimesh = mm
				mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				mi.custom_aabb = AABB(Vector3(0, -2, 0), Vector3(N, 14, N))
				mi.material_override = m
				mi.layers = DaySky.LAYER   # (the player's own view, not the album's)
				add_child(mi)
				nodes.append(mi)
			sets[src] = [mm, nodes]
	for src: MultiMesh in sets:
		var mm: MultiMesh = sets[src][0]
		var xs: Array = by.get(src, [])
		if mm.mesh != src.mesh:
			mm.mesh = src.mesh
		if mm.instance_count < xs.size():
			mm.instance_count = xs.size() + 16
		for k in xs.size():
			mm.set_instance_transform(k, xs[k])
		mm.visible_instance_count = xs.size()
		for k in (sets[src][1] as Array).size():
			(sets[src][1][k] as Node3D).visible = not xs.is_empty() and k <= sides
	return bare

## How many plants are picked out under `name` ("mark", "hover") at the moment.
func picked_count(name: String) -> int:
	var n := 0
	for src: MultiMesh in _picked.get(name, {}):
		n += (_picked[name][src][0] as MultiMesh).visible_instance_count
	return n

## The woods have changed between their near and far meshes: what is picked out follows.
func _redress_picked() -> void:
	for name: String in _picked:
		for src: MultiMesh in _picked[name]:
			var mm: MultiMesh = _picked[name][src][0]
			if mm.mesh != src.mesh:
				mm.mesh = src.mesh

## These tiles (Vector2i) are marked for clearing. While the player is marking: a warm wash and line on the trees of each, and
## on the ground of a tile with nothing of its own growing on it. Afterwards: pegs round them.
func show_marks(list: Array) -> void:
	_pick_stale = false
	_mark_list = list
	var bare: Array = []
	if _marks_bold or _picked.has("mark"):
		bare = _pick_out("mark", list if _marks_bold else [], Color(MARK_TINT, 0.42), Color(MARK_TINT, 1.0), 1, 4)
	_place_pegs()
	if _marks == null:
		if bare.is_empty():
			return
		var pm := PlaneMesh.new()
		pm.size = Vector2(1.3, 1.3)
		var sm := StandardMaterial3D.new()
		sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		sm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		sm.albedo_color = Color(MARK_TINT, 0.55)
		var glow := GradientTexture2D.new()   # a soft round patch: the undergrowth between the trees, not a square of land
		glow.width = 48
		glow.height = 48
		glow.fill = GradientTexture2D.FILL_RADIAL
		glow.fill_from = Vector2(0.5, 0.5)
		glow.fill_to = Vector2(1.0, 0.5)
		var ramp := Gradient.new()
		ramp.offsets = PackedFloat32Array([0.0, 0.55, 1.0])
		ramp.colors = PackedColorArray([Color.WHITE, Color(1, 1, 1, 0.8), Color(1, 1, 1, 0.0)])
		glow.gradient = ramp
		sm.albedo_texture = glow
		sm.render_priority = 3
		pm.material = sm
		_marks = MultiMesh.new()
		_marks.transform_format = MultiMesh.TRANSFORM_3D
		_marks.mesh = pm
		var mi := MultiMeshInstance3D.new()
		mi.name = "MarkedGround"
		mi.multimesh = _marks
		mi.layers = DaySky.LAYER   # (the player's own view, not the album's)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.custom_aabb = AABB(Vector3(0, -2, 0), Vector3(N, 9, N))
		add_child(mi)
	if _marks.instance_count < bare.size():
		_marks.instance_count = bare.size() + 64
	for k in bare.size():
		var t: Vector2i = bare[k]
		var p := Vector2(t.x + 0.5, t.y + 0.5)
		var up := Vector3(_look_h(p.x - 0.5, p.y) - _look_h(p.x + 0.5, p.y), 1.0, _look_h(p.x, p.y - 0.5) - _look_h(p.x, p.y + 0.5)).normalized()   # (it lies on the slope)
		_marks.set_instance_transform(k, Transform3D(Basis(Quaternion(Vector3.UP, up)), Vector3(p.x, _look_h(p.x, p.y) + 0.07, p.y)))
	_marks.visible_instance_count = bare.size()

## While the clearing tool is in hand its marks are to be seen at a glance: the crowns themselves turn warm.
func bold_marks(on: bool) -> void:
	if on != _marks_bold:
		_marks_bold = on
		show_marks(_mark_list)

## The small pegs round marked land may be seen (Outline asks at every picture: not while watching, walking, taking a picture).
func show_pegs(on: bool) -> void:
	if on != _pegs_shown:
		_pegs_shown = on
		_peg_look()

func _peg_look() -> void:
	if _pegs != null:
		_pegs.visible = _pegs_shown and not _marks_bold and _pegs.multimesh.visible_instance_count > 0

## How many of them are to be seen (for the checks).
func pegs() -> int:
	return _pegs.multimesh.visible_instance_count if _pegs != null and _pegs.visible else 0

## Is anything laid over the marked trees or the ground of marked land (for the checks)?
func marks_drawn() -> int:
	return picked_count("mark") + (_marks.visible_instance_count if _marks != null else 0)

## One peg to a marked tile at the edge of the marked land, on the side that is not marked (first toward the viewer).
func _place_pegs() -> void:
	if _pegs == null:
		if _mark_list.is_empty() or _marks_bold:
			return
		var b := MB.new()
		b.cyl(0.014, 0.019, 0.36, 0, -0.03, 0, Color(0.62, 0.46, 0.28), MB.BARK, 6)
		b.cyl(0.0, 0.014, 0.02, 0, 0.33, 0, Color(0.86, 0.72, 0.48), MB.WOOD, 6)
		b.cyl(0.021, 0.021, 0.035, 0, 0.255, 0, Color(0.72, 0.15, 0.12), MB.COTTON, 7)
		b.box(0.1, 0.05, 0.006, 0.066, 0.235, 0.0, Color(0.76, 0.17, 0.13), MB.COTTON, Vector3(0, 0.12, -0.18))
		b.box(0.07, 0.042, 0.006, 0.142, 0.212, -0.012, Color(0.7, 0.14, 0.12), MB.COTTON, Vector3(0, 0.3, -0.42))
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = b.build()
		_pegs = MultiMeshInstance3D.new()
		_pegs.name = "MarkPegs"
		_pegs.multimesh = mm
		_pegs.layers = DaySky.LAYER   # (the player's own view, not the album's)
		_pegs.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_pegs.custom_aabb = AABB(Vector3(0, -2, 0), Vector3(N, 9, N))
		add_child(_pegs)
	var mm := _pegs.multimesh
	if not _marks_bold:
		var held := {}
		for t: Vector2i in _mark_list:
			held[t] = true
		var at: Array = []
		for t: Vector2i in _mark_list:
			for d: Vector2i in [Vector2i(0, 1), Vector2i(1, 0), Vector2i(0, -1), Vector2i(-1, 0)]:
				if not held.has(t + d):
					var h := fposmod(t.x * 0.618 + t.y * 0.367, 1.0)
					at.append(Vector3(t.x + 0.5 + d.x * 0.42 + d.y * (h - 0.5) * 0.3, h, t.y + 0.5 + d.y * 0.42 + d.x * (h - 0.5) * 0.3))
					break
		if mm.instance_count < at.size():
			mm.instance_count = at.size() + 32
		for k in at.size():
			var p: Vector3 = at[k]
			mm.set_instance_transform(k, Transform3D(Basis(Vector3.UP, p.y * 1.6 - 0.8) * Basis(Vector3.RIGHT, (p.y - 0.5) * 0.16), Vector3(p.x, _look_h(p.x, p.z), p.z)))
		mm.visible_instance_count = at.size()
	_peg_look()

## The trees the hand of the guide passes over (Laying): lit as if they were being marked (an empty list: none).
func show_lit(list: Array) -> void:
	_pick_out("hover", list, Color(MARK_TINT, 0.42), Color(1.0, 0.86, 0.4), 2, 6)

## The top of what grows on a tile, where a sign over it may stand.
func crown_top(t: Vector2i) -> Vector3:
	var key := t.y * N + t.x
	var top := Vector3(t.x + 0.5, _look_h(t.x + 0.5, t.y + 0.5) + 0.3, t.y + 0.5)
	if _cleared.has(key) or _opened.has(key):
		return top
	if not _crowns.has(key):
		_crowns[key] = _measure_crowns(key)
	for c: Array in _crowns[key]:
		if float(c[2]) > top.y:
			top = Vector3((c[0] as Vector2).x, float(c[2]), (c[0] as Vector2).y)
	return top

## The clearing tool's cursor: the trees of this tile picked out in `col` (Vector2i(-1, -1): none). False if the
## tile has nothing growing on it to show.
func show_hover(t: Vector2i, col := Color.WHITE) -> bool:
	var list: Array = [t] if t.x >= 0 else []
	return _pick_out("hover", list, Color(col, 0.24), Color(col, 1.0), 2, 6).is_empty() and t.x >= 0

## The trees that stand in the way of what is being placed, picked out in `col` (an empty list: none).
func show_in_way(list: Array, col := Color.WHITE) -> void:
	_pick_out("hover", list, Color(col, 0.24), Color(col, 1.0), 2, 6)

## The tile whose tree is under a ray from the camera (o: a point of it, d: its direction, downwards), among the
## tiles for which `ok` is true; Vector2i(-1, -1) if the ray reaches the ground without meeting one.
func tree_under(o: Vector3, d: Vector3, ok: Callable) -> Vector2i:
	if d.y > -0.05:
		return Vector2i(-1, -1)
	var p := o + d * ((o.y - 9.0) / -d.y) if o.y > 9.0 else o   # no tree is taller
	var step := d * 0.07
	var over := Vector2i(-99, -99)
	var near: Array = []   # the crowns over this tile and those beside it: gathered once a tile, for a slide looks many times
	var top := 0.0
	while p.y > -0.5:
		var c0 := Vector2i(int(floor(p.x)), int(floor(p.z)))
		if c0 != over:
			over = c0
			near.clear()
			top = -1.0
			for dj: int in [0, -1, 1]:
				for di: int in [0, -1, 1]:
					var i := c0.x + di
					var j := c0.y + dj
					if i < 0 or j < 0 or i >= N or j >= N:
						continue
					var key := j * N + i
					if _cleared.has(key) or _opened.has(key) or _hidden.has(key):
						continue
					if not _crowns.has(key):
						_crowns[key] = _measure_crowns(key)
					for c: Array in _crowns[key]:
						near.append([c, Vector2i(i, j)])
						top = maxf(top, float(c[2]))
		if p.y <= top:
			for e: Array in near:
				var c: Array = e[0]
				if p.y <= float(c[2]) and Vector2(p.x, p.z).distance_to(c[0]) <= float(c[1]) and p.y >= float(c[3]) - 0.2 and ok.call(e[1]):
					return e[1]
		p += step
	return Vector2i(-1, -1)

## The tall plants of a tile as upright rounds: [middle, reach, top, foot].
func _measure_crowns(key: int) -> Array:
	var out: Array = []
	for e: Array in tufts.get(key, []):
		if not (str(_names.get(e[0], "")) in SCREENS) or _aside.has(e):
			continue
		var box: AABB = (_woods[e[0]][0] as Mesh).get_aabb()
		var xf: Transform3D = e[2]
		var k := xf.basis.get_scale().x
		var mid := xf * Vector3(box.get_center().x, 0, box.get_center().z)
		# (a crown is fullest in the middle of its box: three quarters of the half-width keeps taps on thin air out)
		out.append([Vector2(mid.x, mid.z), maxf(0.3, maxf(box.size.x, box.size.z) * 0.5 * k * 0.75), xf.origin.y + box.end.y * k, xf.origin.y])
	return out

## Roads go on ordinary building land and on clearings.
func road_ok(i: int, j: int) -> bool:
	return buildable(i, j) or is_cleared(i, j)

func fell(i: int, j: int) -> bool:
	if not is_tree(i, j):
		return false
	var key := j * N + i
	_stop_regrowth(key)
	_cleared[key] = true
	turn(key)
	_scale_plants(key, 0.0)
	_show_clearings()
	return true

## Something has changed on this tile that a woodcutter may want to know.
func turn(key: int) -> void:
	if turned.size() <= 64:   # (more than that, and they look at everything again)
		turned.append(key)

func regrow(i: int, j: int) -> void:
	var key := j * N + i
	if not _cleared.has(key):
		return
	_cleared.erase(key)
	_paved.erase(key)
	turn(key)
	_show_clearings()
	if not is_inside_tree():
		_scale_plants(key, 1.0)
		return
	# saplings shoot up
	var tw := create_tween()
	_regrowing[key] = tw
	tw.tween_method(func(k: float) -> void: _scale_plants(key, k), 0.05, 1.0, 1.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_callback(func() -> void: _regrowing.erase(key))

## Saplings on a felled tile, at this share of the grown trees' size (0 takes them away again). The tile stays a
## clearing that can be walked on until regrow() closes it.
func sapling(i: int, j: int, k: float) -> void:
	var key := j * N + i
	if _cleared.has(key) and not _regrowing.has(key):
		_scale_plants(key, k)

func _stop_regrowth(key: int) -> void:
	if _regrowing.has(key):
		(_regrowing[key] as Tween).kill()
		_regrowing.erase(key)

## Makes exactly these tiles ([i, j] pairs) the clearings, at once.
func set_cleared(list: Array) -> void:
	for key: int in _cleared.keys() + _regrowing.keys():
		turn(key)
		_stop_regrowth(key)
		_scale_plants(key, 1.0)
	_cleared.clear()
	_paved.clear()
	for t in list:
		if is_tree(int(t[0]), int(t[1])):
			var key := int(t[1]) * N + int(t[0])
			_cleared[key] = true
			turn(key)
			_scale_plants(key, 0.0)
	_show_clearings()

## True when (i, j) is the top-left tile of a tin deposit without a mine.
func deposit_at(i: int, j: int) -> bool:
	var n := deposits.find(Vector2i(i, j))
	return n >= 0 and not _ore_used.has(n)

## Hides (or shows again) the outcrop when a mine is built on (or removed from) a deposit.
func set_deposit_used(i: int, j: int, used: bool) -> void:
	var n := deposits.find(Vector2i(i, j))
	if n < 0:
		return
	if used:
		_ore_used[n] = true
	else:
		_ore_used.erase(n)
	if _ore_mm:
		_ore_mm.set_instance_transform(n, _ore_xf(n, 0.0 if used else 1.0))

func _ore_xf(n: int, k: float) -> Transform3D:
	var p := Vector3(deposits[n].x + 1.0, 0, deposits[n].y + 1.0)
	return Transform3D(Basis(Vector3.UP, [0.0, 0.5, -0.4, 0.25, -0.2][n % 5]).scaled(Vector3(k, k, k)), Vector3(p.x, height(p.x, p.z), p.z))

## Outcrops, stumps and the bare earth under both.
func _build_clearings() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 88
	var b := MB.new()
	Props.ore_outcrop(b, rng)
	var xs: Array = []
	for n in deposits.size():
		xs.append(_ore_xf(n, 1.0))
	_ore_mm = _multi(b.build(), xs).multimesh
	b = MB.new()
	Props.stumps(b, rng)
	_stump_mm = MultiMesh.new()
	_stump_mm.transform_format = MultiMesh.TRANSFORM_3D
	_stump_mm.mesh = b.build()
	_stump_mm.instance_count = _fellable.size()
	var pm := PlaneMesh.new()
	pm.size = Vector2.ONE
	var m := _shader("res://shaders/patch.gdshader")
	m.render_priority = -2
	pm.material = m
	_patch_mm = MultiMesh.new()
	_patch_mm.transform_format = MultiMesh.TRANSFORM_3D
	_patch_mm.mesh = pm
	_patch_mm.instance_count = _fellable.size() + deposits.size()
	for mm: MultiMesh in [_stump_mm, _patch_mm]:
		var mi := MultiMeshInstance3D.new()
		mi.multimesh = mm
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.custom_aabb = AABB(Vector3.ZERO, Vector3(N, 1, N))
		add_child(mi)
	for n in deposits.size():
		var p := _ore_xf(n, 1.0).origin
		_patch_mm.set_instance_transform(n, Transform3D(Basis.IDENTITY.scaled(Vector3(3.1, 1, 3.1)), p + Vector3(0, 0.05, 0)))
	_show_clearings()

func _show_clearings() -> void:
	if _stump_mm == null:
		return
	var n := 0
	var stumps := 0
	for key: int in _cleared:
		@warning_ignore("integer_division")
		var p := Vector3(key % N + 0.5, 0, key / N + 0.5)
		p.y = _look_h(p.x, p.z)
		if _falling.has(key):
			continue
		if not _paved.has(key):   # the ground shader draws the road and its worn edges
			_patch_mm.set_instance_transform(deposits.size() + n, Transform3D(Basis.IDENTITY.scaled(Vector3(1.75, 1, 1.75)), p + Vector3(0, 0.045, 0)))
			n += 1
			var st := _stump(key)   # stand: the stump where the trunk was
			var turn := Basis(Vector3.UP, key * 1.7)
			p = Vector3(st.x, _look_h(st.x, st.y), st.y) - turn * STUMP
			_stump_mm.set_instance_transform(stumps, Transform3D(turn, p))
			stumps += 1
	_patch_mm.visible_instance_count = deposits.size() + n
	_stump_mm.visible_instance_count = stumps
