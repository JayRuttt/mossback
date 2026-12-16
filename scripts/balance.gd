class_name Balance
## All the tuning numbers for the game live here.
## Change a number, press Play, and see how it feels. Nothing else needs editing.

## The three plants. grow_time is in seconds, growth is how much the giant grows
## per item eaten, sell is how many coins the tinyfolk pay per item.
## Adding a plant? Read "Rules for designing a new plant" in ROADMAP.md first:
## it should take 20+ seconds to grow so the giant's mood buff is worth chasing.
const PLANTS := {
	"moss": {
		"name": "Moss Puff", "grow_time": 8.0, "growth": 1.0, "sell": 2,
		"unlock": "", "word": "moss",
		"likes": ["shady", "damp"],
	},
	"glowcap": {
		"name": "Glowcap", "grow_time": 20.0, "growth": 5.0, "sell": 6,
		"unlock": "glowcap_spores", "word": "mushrooms",
		"likes": ["shady", "damp"], "hates": ["warm"],
	},
	# "region" means it only grows in that region. Grow time follows the plant rules
	# in ROADMAP.md. The Beard Forest is always damp, so this takes 20 seconds there.
	"beardberry": {
		"name": "Beardberry", "grow_time": 40.0, "growth": 12.0, "sell": 14,
		"unlock": "beard_comb", "word": "berries", "region": "beard",
	},
	"honeybell": {
		"name": "Honeybell", "grow_time": 40.0, "growth": 20.0, "sell": 20,
		"unlock": "honeybell_seeds", "word": "something sweet",
		"likes": ["warm"], "hates": ["shady"],
	},
	# ---- The helper crops. Each is awkward by hand and shines once helpers tend it.
	# A slow giant: takes minutes, worth a lot. Dull to wait for, ideal for beetles.
	"sunmelon": {
		"name": "Sunmelon", "grow_time": 150.0, "growth": 75.0, "sell": 70,
		"unlock": "sunmelon_seeds", "word": "melon",
		"likes": ["sunny"], "hates": ["damp"],
	},
	# A thirsty plant: it does not grow at all in dry soil. Wants a Waterer or sprinklers.
	"dewcup": {
		"name": "Dewcup", "grow_time": 40.0, "growth": 12.0, "sell": 12,
		"unlock": "dewcup_seeds", "word": "something juicy",
		"hates": ["shady"], "thirsty": true,
	},
	# A pick-again bush: it stays in the ground and fruits again after each picking.
	"pipberry": {
		"name": "Pipberry Bush", "grow_time": 60.0, "growth": 4.0, "sell": 4,
		"unlock": "pipberry_seeds", "word": "pips",
		"likes": ["sunny"], "regrow": 0.6,
	},
	# A good neighbour: worth little itself, but the patches beside it grow faster.
	"humclover": {
		"name": "Hum Clover", "grow_time": 30.0, "growth": 2.0, "sell": 2,
		"unlock": "humclover_seeds", "word": "clover",
		"likes": ["dry"], "helps_neighbours": true,
	},
	# ---- The kitchen crops. Worth very little raw, but they make the best dishes.
	"pepperpod": {
		"name": "Pepper Pod", "grow_time": 50.0, "growth": 3.0, "sell": 3,
		"unlock": "pepperpod_seeds", "word": "something spicy",
		"likes": ["warm"], "hates": ["damp"],
	},
	"doughroot": {
		"name": "Dough Root", "grow_time": 70.0, "growth": 4.0, "sell": 4,
		"unlock": "doughroot_seeds", "word": "bread",
		"likes": ["dry"],
	},
	"fizzcap": {
		"name": "Fizzcap", "grow_time": 45.0, "growth": 3.0, "sell": 3,
		"unlock": "fizzcap_spores", "word": "fizz",
		"likes": ["shady"], "hates": ["warm"],
	},
	"sugarreed": {
		"name": "Sugar Reed", "grow_time": 60.0, "growth": 3.0, "sell": 3,
		"unlock": "sugarreed_seeds", "word": "sugar",
		"likes": ["damp"], "thirsty": true,
	},
	# ---- The Belly Wetland's own two plants. They only grow there.
	"boglily": {
		"name": "Bog Lily", "grow_time": 80.0, "growth": 60.0, "sell": 55,
		"unlock": "boglily_seeds", "word": "lilies", "region": "belly",
	},
	"mudbean": {
		"name": "Mud Bean", "grow_time": 70.0, "growth": 8.0, "sell": 8,
		"unlock": "mudbean_seeds", "word": "beans", "region": "belly", "regrow": 0.5,
	},
	# ---- Two more kitchen ingredients, for the richest dishes.
	"frostmint": {
		"name": "Frost Mint", "grow_time": 55.0, "growth": 4.0, "sell": 4,
		"unlock": "frostmint_seeds", "word": "something cool",
		"likes": ["shady"], "hates": ["sunny"],
	},
	"cocoaburr": {
		"name": "Cocoa Burr", "grow_time": 90.0, "growth": 5.0, "sell": 5,
		"unlock": "cocoaburr_seeds", "word": "chocolate",
		"likes": ["warm"], "hates": ["damp"],
	},
	# ---- Four rare plants. Their seeds come from the Seed Bank ("bank" names the
	# Seed Bank item), and once bought you have them in every garden.
	# The slowest and richest plant in the game.
	"goldroot": {
		"name": "Golden Root", "grow_time": 240.0, "growth": 220.0, "sell": 200,
		"unlock": "", "bank": "goldroot_seeds", "word": "gold",
		"likes": ["dry"], "hates": ["shady"],
	},
	# Loves the wet and the dark. Made for the Rainy Hollow and the Beard Forest.
	"rainbloom": {
		"name": "Rain Bloom", "grow_time": 60.0, "growth": 30.0, "sell": 26,
		"unlock": "", "bank": "rainbloom_seeds", "word": "petals",
		"likes": ["shady", "damp"],
	},
	# Not much growth, but it cheers the giant up five times as much as other food.
	"gigglegourd": {
		"name": "Giggle Gourd", "grow_time": 90.0, "growth": 25.0, "sell": 20,
		"unlock": "", "bank": "gigglegourd_seeds", "word": "something funny",
		"likes": ["warm"], "cheer": 0.1,
	},
	# Two pods on every stalk: each picking gives one extra.
	"twinpea": {
		"name": "Twin Pea", "grow_time": 50.0, "growth": 14.0, "sell": 12,
		"unlock": "", "bank": "twinpea_seeds", "word": "peas",
		"likes": ["sunny"], "hates": ["damp"], "twin": true,
	},
}
const PLANT_ORDER := ["moss", "glowcap", "honeybell", "beardberry", "sunmelon", "dewcup", "pipberry", "humclover",
	"pepperpod", "doughroot", "fizzcap", "sugarreed", "boglily", "mudbean", "frostmint", "cocoaburr",
	"goldroot", "rainbloom", "gigglegourd", "twinpea"]
## The key that picks each seed, in the same order. Z and X also step through them.
## Seeds after the twelfth have no key of their own: step to them with Z and X.
const SEED_KEYS := ["1", "2", "3", "4", "5", "6", "7", "8", "9", "0", "-", "="]

## Dishes from the cooking pot. "needs" is the two or three different plants that go
## in (one of each per portion). A dish is worth far more than its plants were raw.
## Raw worth for comparison is in the comment after each one.
const DISHES := {
	"glowmoss_soup": {
		"name": "Glowmoss Soup", "needs": ["moss", "glowcap"], "growth": 15.0, "sell": 16,
		"word": "soup", "color": Color(0.45, 0.85, 0.7),      # raw: 6
	},
	"honey_moss_cake": {
		"name": "Honey Moss Cake", "needs": ["moss", "honeybell"], "growth": 45.0, "sell": 44,
		"word": "cake", "color": Color(0.95, 0.75, 0.35),      # raw: 21
	},
	"beard_jam": {
		"name": "Beard Jam", "needs": ["beardberry", "honeybell"], "growth": 70.0, "sell": 70,
		"word": "jam", "color": Color(0.65, 0.3, 0.75),        # raw: 32
	},
	"forest_stew": {
		"name": "Forest Stew", "needs": ["moss", "glowcap", "beardberry"], "growth": 45.0, "sell": 44,
		"word": "stew", "color": Color(0.5, 0.45, 0.7),        # raw: 18
	},
	"pip_pie": {
		"name": "Pip Pie", "needs": ["pipberry", "humclover"], "growth": 20.0, "sell": 16,
		"word": "pie", "color": Color(0.9, 0.4, 0.45),         # raw: 6
	},
	"dew_tea": {
		"name": "Clover Dew Tea", "needs": ["dewcup", "humclover"], "growth": 32.0, "sell": 30,
		"word": "tea", "color": Color(0.6, 0.85, 0.95),        # raw: 14
	},
	"melon_feast": {
		"name": "Melon Feast", "needs": ["sunmelon", "dewcup", "beardberry"], "growth": 250.0, "sell": 220,
		"word": "a feast", "color": Color(1.0, 0.6, 0.3),      # raw: 99
	},
	# ---- Dishes made with the kitchen crops: the best food in the game.
	"pepper_soup": {
		"name": "Pepper Soup", "needs": ["pepperpod", "glowcap"], "growth": 75.0, "sell": 68,
		"word": "something hot", "color": Color(0.9, 0.35, 0.2),     # raw: 8
	},
	"honey_bread": {
		"name": "Honey Bread", "needs": ["doughroot", "honeybell"], "growth": 110.0, "sell": 100,
		"word": "bread and honey", "color": Color(0.9, 0.7, 0.4),    # raw: 24
	},
	"fizzy_dew": {
		"name": "Fizzy Dew", "needs": ["fizzcap", "dewcup"], "growth": 90.0, "sell": 80,
		"word": "a fizzy drink", "color": Color(0.6, 0.95, 0.85),    # raw: 15
	},
	"berry_candy": {
		"name": "Berry Candy", "needs": ["sugarreed", "beardberry"], "growth": 105.0, "sell": 95,
		"word": "sweets", "color": Color(0.85, 0.4, 0.8),            # raw: 15
	},
	"pip_tart": {
		"name": "Pip Tart", "needs": ["doughroot", "pipberry", "sugarreed"], "growth": 170.0, "sell": 150,
		"word": "a tart", "color": Color(0.85, 0.3, 0.4),            # raw: 11
	},
	"giant_pizza": {
		"name": "Giant's Pizza", "needs": ["doughroot", "pepperpod", "glowcap"], "growth": 160.0, "sell": 145,
		"word": "pizza", "color": Color(0.95, 0.55, 0.25),           # raw: 12
	},
	"melon_float": {
		"name": "Melon Fizz Float", "needs": ["sunmelon", "fizzcap", "sugarreed"], "growth": 360.0, "sell": 320,
		"word": "a float", "color": Color(1.0, 0.75, 0.6),           # raw: 81
	},
	# ---- Dishes made with the wetland plants and the last two ingredients.
	"bean_stew": {
		"name": "Bean Stew", "needs": ["mudbean", "pepperpod"], "growth": 190.0, "sell": 170,
		"word": "beans", "color": Color(0.6, 0.35, 0.25),            # raw: 11
	},
	"lily_salad": {
		"name": "Lily Salad", "needs": ["boglily", "dewcup"], "growth": 260.0, "sell": 235,
		"word": "salad", "color": Color(0.95, 0.7, 0.85),            # raw: 72
	},
	"mint_tea": {
		"name": "Mint Tea", "needs": ["frostmint", "sugarreed"], "growth": 150.0, "sell": 135,
		"word": "mint tea", "color": Color(0.6, 0.9, 0.8),           # raw: 7
	},
	"hot_cocoa": {
		"name": "Hot Cocoa", "needs": ["cocoaburr", "sugarreed", "honeybell"], "growth": 320.0, "sell": 290,
		"word": "cocoa", "color": Color(0.5, 0.32, 0.22),            # raw: 28
	},
	"chocolate_cake": {
		"name": "Chocolate Cake", "needs": ["cocoaburr", "doughroot", "pipberry"], "growth": 300.0, "sell": 270,
		"word": "chocolate cake", "color": Color(0.42, 0.26, 0.2),   # raw: 13
	},
	"mint_choc_melon": {
		"name": "Mint Choc Melon", "needs": ["frostmint", "cocoaburr", "sunmelon"], "growth": 520.0, "sell": 470,
		"word": "something cold and sweet", "color": Color(0.7, 0.85, 0.6),   # raw: 84
	},
	"midnight_feast": {
		"name": "Midnight Feast", "needs": ["chocolate_cake", "hot_cocoa", "mint_tea"], "growth": 2100.0, "sell": 1900,
		"word": "a midnight feast", "color": Color(0.35, 0.3, 0.55),   # dishes inside: 770
	},
	# The pickler's jar. It is not a recipe: it is made in the pickler's barrel from
	# three of any one plant, and the giant accepts it in place of whatever it craves.
	"pickle_jar": {
		"name": "Pickle Jar", "needs": [], "growth": 12.0, "sell": 10, "wild": true,
		"word": "pickles", "color": Color(0.6, 0.75, 0.35),
	},
	# ---- Feasts: big dishes made from other dishes, at the Feast Table in the village.
	"picnic_basket": {
		"name": "Picnic Basket", "needs": ["glowmoss_soup", "honey_moss_cake"], "growth": 150.0, "sell": 135,
		"word": "a picnic", "color": Color(0.85, 0.75, 0.45),     # dishes inside: 60
	},
	"tea_party": {
		"name": "Tea Party", "needs": ["dew_tea", "berry_candy"], "growth": 340.0, "sell": 300,
		"word": "a tea party", "color": Color(0.8, 0.6, 0.9),      # dishes inside: 137
	},
	"harvest_supper": {
		"name": "Harvest Supper", "needs": ["honey_bread", "pepper_soup", "beard_jam"], "growth": 650.0, "sell": 580,
		"word": "supper", "color": Color(0.9, 0.5, 0.3),           # dishes inside: 255
	},
	"giant_banquet": {
		"name": "Giant's Banquet", "needs": ["giant_pizza", "pip_tart", "melon_float"], "growth": 1800.0, "sell": 1600,
		"word": "a banquet", "color": Color(1.0, 0.85, 0.4),       # dishes inside: 690
	},
}
const FEAST_ORDER := ["picnic_basket", "tea_party", "harvest_supper", "giant_banquet", "midnight_feast"]
const DISH_ORDER := ["glowmoss_soup", "honey_moss_cake", "forest_stew", "beard_jam", "pip_pie", "dew_tea", "melon_feast",
	"pepper_soup", "honey_bread", "fizzy_dew", "berry_candy", "giant_pizza", "pip_tart", "melon_float",
	"mint_tea", "bean_stew", "lily_salad", "chocolate_cake", "hot_cocoa", "mint_choc_melon"]
## The pot holds this many raw plants, of at most this many different kinds.
const POT_CAPACITY := 24
const POT_KINDS := 3
## Cooking takes this long, plus a little for every extra portion.
const POT_TIME := 4.0
const POT_TIME_PER_PORTION := 1.0
## The cook: slower than your own stirring, and only makes dishes you have found.
const COOK_THINK_TIME := 2.0     # seconds the cook waits before starting a batch
const COOK_SLOWNESS := 1.5       # the cook's batches take this many times longer than yours
const COOK_BATCH := 4            # the most portions the cook makes at once
const COOK_SHELF := 12           # the cook stops while this many dishes wait in the pot
## Coins the tinyfolk pay the first time you cook each dish.
const RECIPE_REWARD := 40
const POT_REACH := 3.6      # how close you stand to use the pot


## Plants and dishes are both "items" you can carry, store, sell and feed.
static func is_item(id: String) -> bool:
	return PLANTS.has(id) or DISHES.has(id)

static func is_dish(id: String) -> bool:
	return DISHES.has(id)

## The facts about an item (name, growth, sell...), whether it is a plant or a dish.
static func item(id: String) -> Dictionary:
	return DISHES[id] if DISHES.has(id) else PLANTS[id]

static func item_name(id: String) -> String:
	return item(id)["name"]

## Every item id, plants first, for lists that show what is in a chest or a pot.
static func item_order() -> Array:
	return PLANT_ORDER + DISH_ORDER + ["pickle_jar"] + FEAST_ORDER


## Each Hum Clover next to a patch makes it grow this much faster (two at most count).
const NEIGHBOUR_HELP := 0.25
const NEIGHBOUR_HELP_MAX := 2

## Growth needed to finish each stage. When a stage fills, the giant stirs and grows.
const STAGE_GOALS := [24.0, 400.0, 5000.0, 30000.0]
## After the last stage there is one more, very long bar. Fill it and the giant
## wakes up, which is the end of a run.
const WAKE_GOAL := 150000.0
## How big the giant is at each stage (1.0 = starting size).
const STAGE_SCALE := [1.0, 1.08, 1.17, 1.3, 1.42]
const STAGE_NAMES := ["Fast asleep", "Twitchy", "Yawning", "Stirring", "Rolled over"]
## How many soil patches are open at each stage.
const TILES_PER_STAGE := [6, 12, 18, 30, 30]
## Patches from this number on are the warm Heart Plains, where plants grow faster.
const HEART_PLAINS_START := 18
## The Beard Forest: eight patches on the ground in front of the chin, opened by
## buying the Beard Comb. It is shady and damp: soil there never dries out, and
## moss loves it.
const BEARD_START := 30
const BEARD_TILES := 8
## The Belly Wetland: twelve patches on the ground beside the giant's right side.
## They are uncovered when the giant rolls over (the stage below). Sunny and always wet.
const BELLY_START := 38
const BELLY_TILES := 12
const BELLY_STAGE := 4

## Watering
const WATER_TIME := 45.0   # seconds a patch stays wet
const WATER_SPEED := 2.0   # growth speed multiplier while wet
## Each harvest makes the soil a bit richer, up to +50% growth speed.
const FERTILITY_PER_HARVEST := 0.1
const FERTILITY_SPEED_BONUS := 0.5

## Carrying
const CARRY_HANDS := 4
const CARRY_BASKET := 8
const CARRY_TOWER := 20
const CARRY_BEETLE := 4

## Snoring. Volume is in decibels: lower is quieter (-80 is silent).
const SNORE_VOLUME_DB := -16.0
const SNORE_GAP_MIN := 9.0    # seconds between snores
const SNORE_GAP_MAX := 15.0

## Contentment: the giant's mood, from 0.0 (grumpy) to 1.0 (blissful).
## A happy giant makes every plant grow faster. A grumpy one slows them down a little.
## Nothing bad ever happens at zero. It is a bonus to chase, not a punishment.
const MOOD_START := 0.5
const MOOD_PER_ITEM := 0.02          # mood gained per item fed
const MOOD_PER_CRAVED_ITEM := 0.06   # mood gained per item it was dreaming of
const MOOD_LOSS_PER_MINUTE := 0.08   # how fast the mood drifts down
const MOOD_SPEED_AT_WORST := 0.75    # plant growth speed when mood is 0
const MOOD_SPEED_AT_BEST := 1.5      # plant growth speed when mood is 1
const MOOD_RUMBLE_BELOW := 0.3       # the belly rumbles when mood drops under this
## Names for the mood. Each one covers the moods up to the number beside it.
const MOOD_NAMES := [[0.3, "Grumpy"], [0.55, "Peckish"], [0.8, "Content"], [1.01, "Blissful"]]

## Variety: the giant remembers each kind of food for a while after eating it.
## The more different foods it remembers at once, the more growth every meal gives.
const VARIETY_MEMORY := 150.0   # seconds a food stays "remembered"
## Growth multiplier for remembering 0, 1, 2, 3 (or more) different foods.
const VARIETY_BONUS := [1.0, 1.0, 1.25, 1.5, 1.75, 2.0]

## Storage chests: buy at the stall, press Q to put one down anywhere.
const CHEST_CAPACITY := 40           # items one chest holds
const CHEST_KEEP_CLEAR := 2.6        # metres a chest must be from a soil patch

## Cravings: now and then the giant mumbles about a food. Feeding it pays double.
const CRAVING_BONUS := 2.0
const CRAVING_LENGTH := 90.0
## Feed this many of the craved food before the craving ends to "meet" it.
const CRAVING_NEED := 3
## Each craving met in a row adds this much to the craving bonus, up to the cap.
## Miss one and the streak starts again. With a streak of 4, cravings pay x3.
const CRAVING_STREAK_STEP := 0.25
const CRAVING_STREAK_CAP := 8
const MOOD_FOR_MEETING_CRAVING := 0.15   # extra mood when a craving is met
## Dish cravings: once you own the cooking pot, this share of cravings are for a dish
## you could cook with the seeds you own. They last longer, need fewer, and pay more.
const DISH_CRAVING_CHANCE := 0.5
const DISH_CRAVING_BONUS := 3.0
const DISH_CRAVING_LENGTH := 180.0
const DISH_CRAVING_NEED := 2
const MOOD_FOR_MEETING_DISH_CRAVING := 0.3
const CRAVING_GAP_MIN := 70.0
const CRAVING_GAP_MAX := 130.0

## The shop. min_stage is the giant stage that makes the item appear.
## "repeat" items can be bought many times; each one costs cost_growth times more.
const UPGRADES := {
	"watering_can": {
		"name": "Watering Can", "cost": 10, "min_stage": 0,
		"desc": "Press E on a growing plant to water it. Wet plants grow twice as fast.",
	},
	"glowcap_spores": {
		"name": "Glowcap Spores", "cost": 20, "min_stage": 1,
		"desc": "A new crop (press 2). Slower than moss, but five times as filling.",
	},
	"beard_comb": {
		"name": "Beard Comb", "cost": 60, "min_stage": 1,
		"desc": "The tinyfolk comb out the giant's beard. Opens the Beard Forest by the chin, and a new crop that only grows there (press 4).",
	},
	"basket": {
		"name": "Wicker Basket", "cost": 40, "min_stage": 1,
		"desc": "Carry 8 things at once instead of 4.",
	},
	"boots": {
		"name": "Comfy Boots", "cost": 50, "min_stage": 1,
		"desc": "Walk 30% faster. It is a long way to the mouth.",
	},
	"beetle": {
		"name": "Beetle Helper", "cost": 60, "min_stage": 2, "repeat": true,
		"cost_growth": 2.0, "max": 6,
		"desc": "A beetle in a tiny hat. Starts as a Picker. Walk up and press R to make it a Hauler or Waterer.",
	},
	"beetle_boots": {
		"name": "Tiny Boots", "cost": 90, "min_stage": 2, "repeat": true,
		"cost_growth": 2.0, "max": 3,
		"desc": "Six little boots each. Every beetle walks 25% faster.",
	},
	"beetle_packs": {
		"name": "Beetle Backpacks", "cost": 110, "min_stage": 2, "repeat": true,
		"cost_growth": 2.0, "max": 3,
		"desc": "Every beetle carries 2 more things per trip.",
	},
	"seed_bird": {
		"name": "Seed Birds", "cost": 140, "min_stage": 2,
		"desc": "A bird for each region that replants empty patches. Press E at its perch to choose the crop.",
	},
	"vine_chute": {
		"name": "Vine Chute", "cost": 220, "min_stage": 2,
		"desc": "A slide from the giant's back to its mouth. Drop food in at the top and it rolls down by itself.",
	},
	"pepperpod_seeds": {
		"name": "Pepper Pod Seeds", "cost": 300, "min_stage": 2, "needs": "cooking_pot",
		"desc": "A kitchen crop (press 9). Worth almost nothing raw, but it makes hot dishes. Likes the warm Heart Plains, hates damp.",
	},
	"doughroot_seeds": {
		"name": "Dough Root Seeds", "cost": 350, "min_stage": 2, "needs": "cooking_pot",
		"desc": "A kitchen crop (press 0). A floury root for breads, tarts and pizza. Slow. Likes dry ground.",
	},
	"fizzcap_spores": {
		"name": "Fizzcap Spores", "cost": 400, "min_stage": 2, "needs": "cooking_pot",
		"desc": "A kitchen crop (press -). A bubbly mushroom for drinks and floats. Likes shade, hates warmth.",
	},
	"sugarreed_seeds": {
		"name": "Sugar Reed Seeds", "cost": 450, "min_stage": 2, "needs": "cooking_pot",
		"desc": "A kitchen crop (press =). Sweetens candy, tarts and floats. Only grows in wet soil, and likes it damp.",
	},
	"frostmint_seeds": {
		"name": "Frost Mint Seeds", "cost": 600, "min_stage": 3, "needs": "cooking_pot",
		"desc": "A kitchen crop (step to it with Z or X). Cool leaves for teas and sweets. Likes shade, hates sun.",
	},
	"cocoaburr_seeds": {
		"name": "Cocoa Burr Seeds", "cost": 900, "min_stage": 3, "needs": "cooking_pot",
		"desc": "A kitchen crop (step to it with Z or X). Slow, prickly, and the start of everything chocolate. Likes warmth, hates damp.",
	},
	"mudbean_seeds": {
		"name": "Mud Bean Seeds", "cost": 700, "min_stage": 4,
		"desc": "Only grows in the Belly Wetland (step to it with Z or X). A bean bush that crops again and again, for stews.",
	},
	"boglily_seeds": {
		"name": "Bog Lily Bulbs", "cost": 800, "min_stage": 4,
		"desc": "Only grows in the Belly Wetland (step to it with Z or X). A big flower the giant loves raw, and better in a salad.",
	},
	"cook": {
		"name": "Tinyfolk Cook", "cost": 500, "min_stage": 2, "needs": "cooking_pot",
		"desc": "A cook moves in beside the pot. Choose a dish you have found in the recipe book (B) and the cook makes it for as long as the plants arrive.",
	},
	"baker": {
		"name": "Village Baker", "cost": 900, "min_stage": 3, "needs": "cooking_pot",
		"desc": "A baker opens an oven in the village. Bakes cakes, pies, bread, tarts and pizza by itself, and every batch comes with one extra.",
	},
	"stewmaker": {
		"name": "Village Stew-maker", "cost": 900, "min_stage": 3, "needs": "cooking_pot",
		"desc": "A stew-maker sets up a huge cauldron in the village. Makes soups, stews and drinks, eight at a time and faster than you.",
	},
	"pickler": {
		"name": "Village Pickler", "cost": 700, "min_stage": 3, "needs": "cooking_pot",
		"desc": "A pickler rolls a barrel into the village. Three of any one plant make a Pickle Jar, which the giant accepts in place of whatever it is craving.",
	},
	"snail": {
		"name": "Garden Snail", "cost": 400, "min_stage": 2, "repeat": true,
		"cost_growth": 2.0, "max": 2,
		"desc": "A snail tends a garden on the ground: the Beard Forest or the Belly Wetland. Slow, but it carries 12. It fills a chest nearby, or feeds the giant. Press R next to it to move it.",
	},
	"moth": {
		"name": "Lantern Moth", "cost": 600, "min_stage": 3, "repeat": true, "needs": "cooking_pot",
		"cost_growth": 1.6, "max": 3,
		"desc": "A moth flies finished dishes from the cooking pot and the village kitchens straight to the mouth, three at a time. It leaves alone any kitchen that has a vine belt.",
	},
	"feast_table": {
		"name": "Feast Table", "cost": 1500, "min_stage": 3, "needs": "cooking_pot",
		"desc": "A long table in the village where dishes are laid out together as a feast. A feast is worth far more than its dishes. Press R at it to choose the feast.",
	},
	"vine_belt": {
		"name": "Vine Belt", "cost": 120, "min_stage": 2, "repeat": true,
		"cost_growth": 1.5, "max": 6,
		"desc": "A moving vine you lay yourself. Press V at a chest or the cooking pot, then V where it should go: the pot, the mouth, a chest or the chute.",
	},
	"cooking_pot": {
		"name": "Cooking Pot", "cost": 250, "min_stage": 2,
		"desc": "A big pot beside the giant's mouth. Drop in two or three different plants and stir them into a dish worth far more.",
	},
	"pipberry_seeds": {
		"name": "Pipberry Cuttings", "cost": 180, "min_stage": 2,
		"desc": "A bush (press 7). Slow to start, then fruits again and again without replanting. Likes sun.",
	},
	"humclover_seeds": {
		"name": "Hum Clover Seeds", "cost": 200, "min_stage": 2,
		"desc": "A good neighbour (press 8). Worth little, but the patches beside it grow 25% faster.",
	},
	"dewcup_seeds": {
		"name": "Dewcup Seeds", "cost": 260, "min_stage": 2,
		"desc": "A thirsty crop (press 6). Only grows in wet soil, so give it a Waterer beetle.",
	},
	"sunmelon_seeds": {
		"name": "Sunmelon Seeds", "cost": 400, "min_stage": 2,
		"desc": "A huge, slow crop (press 5). Takes minutes to grow and is worth a feast. Loves the sunny back.",
	},
	"trowel": {
		"name": "Shiny Trowel", "cost": 120, "min_stage": 2,
		"desc": "Every harvest gives 2 items instead of 1.",
	},
	"honeybell_seeds": {
		"name": "Honeybell Seeds", "cost": 150, "min_stage": 2,
		"desc": "A sweet new crop (press 3). Slow to grow, very filling.",
	},
	"tower_pack": {
		"name": "Tower Pack", "cost": 200, "min_stage": 2,
		"desc": "Carry 20 things in a wobbly tower on your head.",
	},
	"chest": {
		"name": "Storage Chest", "cost": 30, "min_stage": 0, "repeat": true,
		"cost_growth": 2.0, "max": 4,
		"desc": "Press Q to put it down anywhere. Holds 40 crops, so you can save food for a craving.",
	},
	# ---- Things the villagers bring to the stall once you have helped them.
	# "favour" is how many village requests you must have filled first.
	"big_chests": {
		"name": "Carpenter's Chests", "cost": 300, "min_stage": 2, "favour": 2,
		"desc": "The village carpenter rebuilds your chests. Every chest holds 80 instead of 40.",
	},
	"long_belts": {
		"name": "Rope-maker's Vines", "cost": 450, "min_stage": 2, "favour": 4,
		"desc": "Stronger vine from the rope-maker. Belts reach half as far again.",
	},
	"market_day": {
		"name": "Market Day", "cost": 700, "min_stage": 2, "favour": 6,
		"desc": "The village holds a weekly market. Everything you sell at the stall earns half as much again.",
	},
	"sprinkler": {
		"name": "Dew Sprinklers", "cost": 600, "min_stage": 3,
		"desc": "Every patch stays watered forever. No more watering by hand.",
	},
}
const UPGRADE_ORDER := [
	"watering_can", "chest", "glowcap_spores", "beard_comb", "basket", "boots", "beetle",
	"beetle_boots", "beetle_packs", "seed_bird", "vine_chute", "cooking_pot", "vine_belt", "cook", "baker", "stewmaker", "pickler", "feast_table",
	"snail", "moth",
	"pepperpod_seeds", "doughroot_seeds", "fizzcap_spores", "sugarreed_seeds",
	"frostmint_seeds", "cocoaburr_seeds", "mudbean_seeds", "boglily_seeds",
	"pipberry_seeds", "humclover_seeds", "dewcup_seeds", "sunmelon_seeds",
	"trowel", "honeybell_seeds", "tower_pack", "sprinkler",
	"big_chests", "long_belts", "market_day",
]


# ------------------------------------------------------------------ hiccups --
## Every so often the sleeping giant hiccups. Every ripe plant is shaken loose,
## and a loose plant gives extra when you pick it before it settles again.
const HICCUP_GAP_MIN := 80.0     # seconds between hiccups
const HICCUP_GAP_MAX := 140.0
const HICCUP_LOOSE_TIME := 25.0  # how long plants stay loose
const HICCUP_BONUS := 1          # extra items from picking a loose plant
const HICCUP_HOP := 7.0          # how hard the hiccup bounces the player


# ------------------------------------------------------------------- sneezes --
## Tug the nose hair that dangles beside the mouth and the giant sneezes you
## all the way up to the garden on its back. A free ride after feeding.
const SNEEZE_WINDUP := 1.1       # seconds of "ah... ah..." before the CHOO
const SNEEZE_FLIGHT := 2.4       # seconds in the air
const SNEEZE_ARC := 26.0         # how high the flight goes (for a size-1 giant)
const SNEEZE_COOLDOWN := 10.0    # seconds before the nose can be tickled again


# -------------------------------------------------------------- beetle jobs --
## Each beetle has one job. Walk up to a beetle and press R to change it.
const BEETLE_JOBS := {
	"pick": {"name": "Picker", "desc": "picks ripe plants and replants them, filling a chest on the back if there is one"},
	"haul": {"name": "Hauler", "desc": "carries food from your chests to the mouth"},
	"water": {"name": "Waterer", "desc": "waters growing plants that have gone dry"},
}
const BEETLE_JOB_ORDER := ["pick", "haul", "water"]
const BEETLE_NAMES := ["Bertie", "Mo", "Pip", "Dot", "Gus", "Nell"]
const BEETLE_WATER_BELOW := 5.0   # waterers top up a patch with fewer seconds of water than this
const BEETLE_TALK_REACH := 4.0    # how close you need to be to give a beetle orders
const BEETLE_SPEED := 6.0              # metres per second with no boots
const BEETLE_SPEED_PER_BOOTS := 0.25   # each Tiny Boots upgrade adds this share of speed
const BEETLE_CARRY_PER_PACK := 2       # each Beetle Backpacks upgrade adds this many items


# ---------------------------------------------------------------- regions --
## The places you can garden. Seed birds work one region each.
## "traits" say what a region is like. Plants grow faster where they find traits
## they like and slower where they find ones they hate (see PLANTS).
const REGIONS := {
	"back": {"name": "Spine Meadow", "traits": ["sunny", "dry"]},
	"beard": {"name": "Beard Forest", "traits": ["shady", "damp"]},
	"belly": {"name": "Belly Wetland", "traits": ["sunny", "damp"]},
}
## Some patches are special. The Heart Plains sit over the giant's heart.
const HEART_PLAINS_TRAITS := ["warm"]
const PLACE_LIKE_SPEED := 1.4    # growth speed multiplier for each trait a plant likes
const PLACE_HATE_SPEED := 0.7    # ... and for each trait it hates
const TRAIT_WORDS := {
	"sunny": "sunny", "dry": "dry", "shady": "shady", "damp": "damp", "warm": "warm",
}
const REGION_ORDER := ["back", "beard", "belly"]
const BIRD_PECK_TIME := 0.8   # seconds a seed bird spends planting one patch
const BIRD_PERCH_REACH := 3.0 # how close you stand to a perch to choose its crop


# --------------------------------------------------------------- vine chute --
const CHUTE_TIME := 7.0     # seconds food takes to roll from the back to the mouth
const CHUTE_REACH := 3.0


# ------------------------------------------------------------ more helpers --
## Snails look after the gardens on the ground (the Beard Forest and the Belly
## Wetland), where beetles do not go. They are slow but carry a lot.
const SNAIL_SPEED := 2.6
const SNAIL_CARRY := 12
const SNAIL_NAMES := ["Shelly", "Bramble"]
const SNAIL_REGIONS := ["beard", "belly"]
const SNAIL_TALK_REACH := 4.0
## Lantern moths fly finished dishes from the pot and the village kitchens to the
## mouth. They are quick, ignore the ground, and carry a few at a time.
const MOTH_SPEED := 11.0
const MOTH_CARRY := 3


# ------------------------------------------------------- specialist kitchens --
## Three specialist cooks, each with a kitchen of their own in the village. They
## work by themselves: give them plants (by hand or by vine belt) and collect dishes.
## "dishes" is what each one can make, "batch" is the most portions at once,
## "time" scales how long a batch takes, and "extra" is free dishes per batch.
const KITCHENS := {
	"baker": {
		"name": "the baker", "title": "Baker's Oven", "upgrade": "baker", "spot": Vector3(24.0, 0.0, -49.0),
		"dishes": ["honey_moss_cake", "pip_pie", "honey_bread", "giant_pizza", "pip_tart", "chocolate_cake"],
		"batch": 4, "time": 1.0, "extra": 1,
	},
	"stewmaker": {
		"name": "the stew-maker", "title": "Stew-maker's Cauldron", "upgrade": "stewmaker", "spot": Vector3(18.0, 0.0, -58.5),
		"dishes": ["glowmoss_soup", "forest_stew", "dew_tea", "pepper_soup", "fizzy_dew", "melon_feast", "melon_float",
			"mint_tea", "bean_stew", "hot_cocoa"],
		"batch": 8, "time": 0.75, "extra": 0,
	},
	"pickler": {
		"name": "the pickler", "title": "Pickler's Barrel", "upgrade": "pickler", "spot": Vector3(25.0, 0.0, -67.5),
		"dishes": ["pickle_jar"], "batch": 4, "time": 1.0, "extra": 0,
	},
	# The feast table is a kitchen that takes dishes instead of plants.
	"feast": {
		"name": "the feast table", "title": "Feast Table", "upgrade": "feast_table", "spot": Vector3(12.0, 0.0, -59.5),
		"dishes": FEAST_ORDER, "batch": 2, "time": 1.5, "extra": 0, "takes_dishes": true,
	},
}
const KITCHEN_ORDER := ["baker", "stewmaker", "pickler", "feast"]
const KITCHEN_CAPACITY := 24     # raw plants a specialist kitchen holds
const KITCHEN_SHELF := 16        # it stops while this many dishes wait to be collected
const KITCHEN_REACH := 3.6
const PICKLE_NEEDS := 3          # plants of one kind that go into one Pickle Jar


# ------------------------------------------------------------------ village --
## The tinyfolk village beside the stall. It appears at this stage and gains huts
## as the giant grows. Villagers post one request at a time on the notice board.
const VILLAGE_STAGE := 2
const VILLAGE_HUTS := [0, 0, 2, 4, 6]      # huts at each giant stage
const VILLAGE_PAY := 3.0                   # a request pays this many times the stall price
const VILLAGE_SKIP_WAIT := 45.0            # seconds before you can ask for another request again
const VILLAGE_REACH := 4.0                 # how close you stand to the notice board
const VILLAGER_NAMES := ["Mayor Pip", "Nan Thimble", "Old Burr", "Dot the Baker", "Captain Acorn", "Little Fen"]
const BIG_CHEST_CAPACITY := 80
const LONG_BELT_BONUS := 1.5
const MARKET_DAY_BONUS := 1.5


# ------------------------------------------------------------------ valleys --
# Where the giant sleeps. Each valley after the first changes one rule. You can
# move to another valley once you have woken a giant.
const VALLEYS := {
	"sunny": {"name": "Sunny Vale", "the_name": "Sunny Vale",
		"desc": "The first valley. Sunny and dry on the giant's back, shady and damp below."},
	"rain": {"name": "Rainy Hollow", "the_name": "the Rainy Hollow",
		"desc": "It always rains here. Soil never dries out, so nothing needs watering.\nBut nowhere is sunny or dry: every patch counts as shady and damp."},
}
const VALLEY_ORDER := ["sunny", "rain"]
## In the rain, a patch that would be sunny is shady, and a dry one is damp.
const RAIN_TRAIT_SWAPS := {"sunny": "shady", "dry": "damp"}


# Golden seeds are earned when the giant wakes up. They buy things you keep
# for every garden after that, even after "Start a new garden".

## Golden seeds for waking the giant, plus one per recipe found and one per
## so many tinyfolk requests done.
const BANK_SEEDS_PER_WAKE := 10
const BANK_REQUESTS_PER_SEED := 5

## "costs" has one price per level. "amount" is what one level gives.
const BANK_UPGRADES := {
	"pocket_money": {"name": "Pocket Money", "costs": [3, 6, 10], "amounts": [60, 200, 500],
		"desc": "Every new garden starts with coins in your pocket: 60, then 200, then 500."},
	"green_thumb": {"name": "Green Thumb", "costs": [5, 9, 14], "amount": 0.1,
		"desc": "Every plant grows 10% faster, per level."},
	"big_appetite": {"name": "Big Appetite", "costs": [5, 9, 14], "amount": 0.1,
		"desc": "Everything the giant eats gives 10% more growth, per level."},
	"deep_pockets": {"name": "Deep Pockets", "costs": [4, 8], "amount": 2,
		"desc": "You carry 2 more things, per level."},
	"old_friend": {"name": "Old Friend", "costs": [8], "amount": 1,
		"desc": "A beetle remembers you. Every new garden starts with one helper beetle."},
	"family_cookbook": {"name": "Family Cookbook", "costs": [10], "amount": 1,
		"desc": "You remember every recipe you have ever found. New gardens start with them in the book."},
	"goldroot_seeds": {"name": "Golden Root seeds", "costs": [12], "amount": 1,
		"desc": "A rare plant. Takes four minutes to grow and is worth more than anything else raw. Likes dry soil, hates shade."},
	"rainbloom_seeds": {"name": "Rain Bloom seeds", "costs": [12], "amount": 1,
		"desc": "A rare plant. Loves shade and damp, so it thrives in the Beard Forest and all over the Rainy Hollow."},
	"gigglegourd_seeds": {"name": "Giggle Gourd seeds", "costs": [12], "amount": 1,
		"desc": "A rare plant. It makes the giant laugh in its sleep: each one lifts its mood five times as much as other food."},
	"twinpea_seeds": {"name": "Twin Pea seeds", "costs": [12], "amount": 1,
		"desc": "A rare plant. Two pods on every stalk, so each picking gives one extra. Likes sun, hates damp."},
}
const BANK_ORDER := ["pocket_money", "green_thumb", "big_appetite", "deep_pockets", "old_friend", "family_cookbook",
	"goldroot_seeds", "rainbloom_seeds", "gigglegourd_seeds", "twinpea_seeds"]


# --------------------------------------------------------------- vine belts --
const BELT_SPEED := 4.0       # metres per second that food rides along a belt
const BELT_INTERVAL := 1.5    # seconds between one item setting off and the next
const BELT_MAX_LENGTH := 36.0 # the longest belt you can lay, in metres (for a size-1 giant)    # how close you stand to the top to drop food in


# ------------------------------------------------------------ away progress --
## What happens while the game is closed. Plants keep growing. If you have Picker
## beetles, they keep feeding the giant too, at a share of their normal pace.
const AWAY_MIN_SECONDS := 60.0      # shorter breaks than this change nothing
const AWAY_MAX_SECONDS := 7200.0    # at most two hours of away time counts
const AWAY_HELPER_SHARE := 0.5      # beetles work at half speed with nobody watching
const AWAY_TRIP_WALK := 55.0        # seconds for a beetle's round trip to the mouth on foot
const AWAY_TRIP_CHUTE := 20.0       # the same with the vine chute
