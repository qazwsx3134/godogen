extends RefCounted

## Mineral rarity catalog.
## Indices 0..3 preserve original IDs, prices, and Finds indices for existing progression/tests:
##   0 = 碎石 (Rubble, tier 0)
##   1 = 石英 (Quartz, tier 0)
##   2 = 方解石 (Calcite, tier 1 warm shimmer)
##   3 = 紫水晶 (Amethyst, tier 2 rare violet aura)
##   4 = 緋紅星鑽 (Star Ruby, tier 3 epic rare crimson-gold double aura)
##   5 = 虹晶石心 (Prismatic Core, tier 4 UNIQUE once-per-run rainbow aura + crafting material)
const LOOT: Array[Dictionary] = [
	{
		"id": &"rubble", "name": "碎石", "price": 2, "weight": 53.0, "find": 3,
		"rare": false, "unique": false, "rarity_tier": 0,
		"color": Color("8b9290"), "clue": "灰暗粗粒",
	},
	{
		"id": &"quartz", "name": "石英", "price": 8, "weight": 24.5, "find": 0,
		"rare": false, "unique": false, "rarity_tier": 0,
		"color": Color("9ce8e6"), "clue": "透亮晶面",
	},
	{
		"id": &"calcite", "name": "方解石", "price": 15, "weight": 14.0, "find": 1,
		"rare": false, "unique": false, "rarity_tier": 1,
		"color": Color("f6c25b"), "clue": "金色解理",
	},
	{
		"id": &"amethyst", "name": "紫水晶", "price": 60, "weight": 5.8, "find": 2,
		"rare": true, "unique": false, "rarity_tier": 2,
		"color": Color("b975ff"), "clue": "紫色晶光",
	},
	{
		"id": &"star_ruby", "name": "緋紅星鑽", "price": 140, "weight": 2.0, "find": 4,
		"rare": true, "unique": false, "rarity_tier": 3,
		"color": Color("ff5874"), "clue": "星芒紅焰",
	},
	{
		"id": &"prismatic_core", "name": "虹晶石心", "price": 320, "weight": 0.7, "find": 5,
		"rare": true, "unique": true, "rarity_tier": 4,
		"color": Color("ffffff"), "clue": "七彩虹暈",
	},
]

const UNIQUE_INDEX := 5
const STAR_RUBY_INDEX := 4


static func draw_mineral(
	random: RandomNumberGenerator,
	hardness: int,
	demo: bool,
	unique_claimed: bool = false,
	rare_boost: float = 1.0
) -> int:
	if hardness == 3 and not demo:
		return 3
	var weights := PackedFloat32Array()
	for loot in LOOT:
		var w := float(loot.weight)
		if bool(loot.rare):
			w *= rare_boost
		weights.append(w)
	if unique_claimed:
		weights[UNIQUE_INDEX] = 0.0
	if not demo:
		weights[3] = 0.0
		weights[STAR_RUBY_INDEX] = 0.0
		weights[UNIQUE_INDEX] = 0.0
		if hardness == 2:
			weights = PackedFloat32Array([10.0, 25.0, 65.0, 0.0, 0.0, 0.0])
	return random.rand_weighted(weights)
