extends Node
## The brain of the game. It is loaded automatically and is reachable from every
## script as "Game".
##
## ALL the game's data lives here (coins, growth, soil patches, upgrades), kept
## apart from the 3D things that show it. Nothing else changes this data directly.
## Instead, a player or a beetle politely asks with a request_...() function and
## says who they are (actor_id). That habit is what would make co-op possible later:
## those requests could become network messages.

signal changed                     ## Something changed, the screen should refresh.
signal tile_changed(index: int)
signal stage_changed(new_stage: int)
signal fed(actor_id: int, items: Array, growth_gained: float)
signal toast(text: String)         ## A short message for the player.
signal craving_changed
signal craving_met                 ## Enough of the craved food was fed in time.
signal craving_missed              ## The craving ended without being met.
signal belly_rumbled               ## The giant is getting grumpy.
signal beetle_job_changed(beetle_index: int)
signal sneezed(actor_id: int)      ## The giant sneezed and sent this actor flying to the garden.
signal hiccuped(loosened: int)     ## The giant hiccuped and shook this many ripe plants loose.
signal dish_cooked(dish_id: String, portions: int, is_new: bool)
signal woke                        ## The last bar is full: the giant wakes up.
signal game_reset

const SAVE_PATH := "user://mossback_save.json"
## The Seed Bank has its own file, so starting a new garden does not empty it.
const BANK_PATH := "user://mossback_bank.json"
const PLAYER_ID := 1
const FIRST_BEETLE_ID := 100
const FIRST_BIRD_ID := 200
const CHUTE_ID := 300               ## The vine chute "feeds" the giant under this id.
const FIRST_SNAIL_ID := 500
const FIRST_MOTH_ID := 600
const FIRST_BELT_ID := 400           ## Vine belts that end at the mouth feed the giant under 400, 401...
const TOTAL_TILES := 50

var coins: int = 0
var growth: float = 0.0            ## Growth inside the current stage.
var stage: int = 0
var tiles: Array = []              ## One Dictionary per soil patch.
var upgrades: Dictionary = {}      ## upgrade id -> how many are owned
var inventories: Dictionary = {}   ## actor id -> Array of plant ids being carried
var stats: Dictionary = {}
var craving: String = ""           ## Plant id the giant is dreaming about, or "".
var craving_time_left: float = 0.0
var craving_fed: int = 0            ## How many of the craved food it has had this craving.
var craving_streak: int = 0         ## Cravings met in a row.
var contentment: float = Balance.MOOD_START   ## The giant's mood, 0.0 to 1.0.

var chests: Array = []              ## Placed chests: {"x", "y", "z", "items"}. Position is for a size-1 giant.
var woken := false                   ## True once the giant has woken up in this garden.
var play_seconds: float = 0.0        ## How long this garden has been played.
var valley: String = "sunny"          ## Which valley this garden is in (see Balance.VALLEYS).
var bank_seeds: int = 0               ## Golden seeds waiting to be spent in the Seed Bank.
var bank_upgrades: Dictionary = {}    ## Seed Bank upgrade id -> level. Kept between gardens.
var bank_recipes: Array = []          ## Every dish ever found, in any garden.
var wakes: int = 0                    ## How many giants you have woken.
var last_wake_seeds: int = 0          ## What the latest wake paid, for the ending screen.
var skip_title := false              ## Set to go straight back into the garden after a reload.
var away_report: String = ""         ## What happened while the game was closed, for the welcome-back message.
var chute_items: Array = []          ## Food rolling down the vine chute: {"plant", "time_left"}.
var bird_crops: Dictionary = {}      ## region id -> plant id the seed bird sows there ("" or missing = resting)
var snail_regions: Array = []         ## One region id per snail ("beard", "belly" or "" for resting).
var kitchens: Dictionary = {}         ## Specialist kitchens: id -> {"items", "cooking", "ready", "order"}.
var village_request: Dictionary = {}  ## What the villagers want: {"who", "item", "need", "given"}, or empty.
var village_done: int = 0            ## How many village requests have been filled (the village's favour).
var village_skip_wait: float = 0.0   ## Seconds until you may ask for a different request.
var belts: Array = []                ## Vine belts: {"from": {"kind", "index"}, "to": {...}, "items": [{"item", "time_left"}], "wait", "blocked"}
var chute_to_pot: bool = false       ## True when the vine chute drops food in the cooking pot instead of the mouth.
var cook_dish: String = ""           ## The dish the tinyfolk cook has been told to make, or "".
var _cook_wait: float = 0.0
var pot_items: Array = []            ## Raw plants waiting in the cooking pot.
var pot_cooking: Dictionary = {}     ## What is bubbling: {"dish", "portions", "time_left"}, or empty.
var pot_ready: Array = []            ## Finished dishes waiting in the pot to be taken.
var known_dishes: Array = []         ## Dish ids the player has cooked at least once.
var dish_counts: Dictionary = {}     ## dish id -> how many portions have been cooked, for the recipe book.
var tried_mixes: Array = []          ## Mixes that turned out to be mush, like "glowcap+honeybell".
var beetle_jobs: Array = []         ## One job id per beetle (see Balance.BEETLE_JOBS). Missing means "pick".
var recent_foods: Dictionary = {}   ## plant id -> seconds until the giant forgets it

var _rumble_ready := true
var _next_craving_in: float = 90.0
var _next_hiccup_in: float = 100.0
var sneeze_wait: float = 0.0        ## Seconds until the nose can be tickled again.
var _tick_timer: float = 0.0
var _save_timer: float = 0.0


func _ready() -> void:
	_setup_controls()
	load_bank()
	_new_game_data()
	load_game()


func _process(delta: float) -> void:
	# The garden only needs to update a few times per second.
	_tick_timer += delta
	if _tick_timer >= 0.2:
		_tick_garden(_tick_timer)
		_tick_timer = 0.0
	_tick_craving(delta)
	_tick_mood(delta)
	_tick_variety(delta)
	_tick_hiccup(delta)
	_tick_chute(delta)
	_tick_pot(delta)
	_tick_cook(delta)
	_tick_belts(delta)
	_tick_village(delta)
	_tick_kitchens(delta)
	play_seconds += delta
	sneeze_wait = maxf(0.0, sneeze_wait - delta)
	_save_timer += delta
	if _save_timer >= 20.0:
		_save_timer = 0.0
		save_game()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		save_game()


# ---------------------------------------------------------------- questions --

func unlocked_tile_count() -> int:
	return Balance.TILES_PER_STAGE[mini(stage, Balance.TILES_PER_STAGE.size() - 1)]

func is_beard_tile(index: int) -> bool:
	return index >= Balance.BEARD_START and index < Balance.BELLY_START

func is_belly_tile(index: int) -> bool:
	return index >= Balance.BELLY_START

## The forest and the wetland never dry out.
func is_always_wet(index: int) -> bool:
	return valley == "rain" or index >= Balance.BEARD_START

## True while a ripe plant here has been shaken loose by a hiccup.
func is_tile_loose(index: int) -> bool:
	return tiles[index].get("loose", 0.0) > 0.0


func is_tile_unlocked(index: int) -> bool:
	if index < 0 or index >= TOTAL_TILES:
		return false
	if is_belly_tile(index):
		return stage >= Balance.BELLY_STAGE
	if is_beard_tile(index):
		return has_upgrade("beard_comb")
	return index < unlocked_tile_count()

## The numbers of every soil patch that is open right now, in any region.
func unlocked_tiles() -> Array:
	var open: Array = []
	for i in TOTAL_TILES:
		if is_tile_unlocked(i):
			open.append(i)
	return open

## Some plants only grow in one region. Returns "" if the plant can go on this
## patch, or a short reason why not.
func why_not_plant(tile_index: int, plant_id: String) -> String:
	var region: String = Balance.PLANTS[plant_id].get("region", "")
	if region == "beard" and not is_beard_tile(tile_index):
		return "%s only grows in the Beard Forest, by the chin." % Balance.PLANTS[plant_id]["name"]
	if region == "belly" and not is_belly_tile(tile_index):
		return "%s only grows in the Belly Wetland, beside the giant." % Balance.PLANTS[plant_id]["name"]
	return ""

func is_final_stage() -> bool:
	return stage >= Balance.STAGE_GOALS.size()

func stage_goal() -> float:
	if is_final_stage():
		return Balance.WAKE_GOAL
	return Balance.STAGE_GOALS[stage]

func giant_scale() -> float:
	return Balance.STAGE_SCALE[mini(stage, Balance.STAGE_SCALE.size() - 1)]

func upgrade_count(id: String) -> int:
	return int(upgrades.get(id, 0))

func has_upgrade(id: String) -> bool:
	return upgrade_count(id) > 0

func upgrade_cost(id: String) -> int:
	var info: Dictionary = Balance.UPGRADES[id]
	var cost := float(info["cost"])
	if info.get("repeat", false):
		cost *= pow(float(info.get("cost_growth", 1.0)), upgrade_count(id))
	return int(round(cost))

func can_buy_more(id: String) -> bool:
	var info: Dictionary = Balance.UPGRADES[id]
	if info.get("repeat", false):
		return upgrade_count(id) < int(info.get("max", 99))
	return not has_upgrade(id)

func is_seed_unlocked(plant_id: String) -> bool:
	# Rare seeds come from the Seed Bank and are yours in every garden.
	var bank_item: String = Balance.PLANTS[plant_id].get("bank", "")
	if bank_item != "":
		return bank_level(bank_item) > 0
	var needed: String = Balance.PLANTS[plant_id]["unlock"]
	return needed == "" or has_upgrade(needed)

## How much faster (or slower) plants grow because of the giant's mood.
func mood_speed() -> float:
	# The Seed Bank's Green Thumb is folded in here, so everything that grows gets it.
	return lerpf(Balance.MOOD_SPEED_AT_WORST, Balance.MOOD_SPEED_AT_BEST, contentment) * (
		1.0 + bank_amount("green_thumb"))

func mood_name() -> String:
	for entry in Balance.MOOD_NAMES:
		if contentment < entry[0]:
			return entry[1]
	return Balance.MOOD_NAMES[-1][1]

## Chests bought but not put down yet.
func chest_capacity() -> int:
	return Balance.BIG_CHEST_CAPACITY if has_upgrade("big_chests") else Balance.CHEST_CAPACITY

func belt_max_length() -> float:
	return Balance.BELT_MAX_LENGTH * (Balance.LONG_BELT_BONUS if has_upgrade("long_belts") else 1.0)

func chests_in_pocket() -> int:
	return upgrade_count("chest") - chests.size()

## Where a chest stands, for a giant of the given size. Chests are stored in
## "size 1" space so they ride along when the giant grows.
func chest_position(index: int, giant_size: float) -> Vector3:
	var chest: Dictionary = chests[index]
	return Vector3(chest["x"], chest["y"], chest["z"]) * giant_size

## What a soil patch is like: its region's traits plus any special ones of its own.
func tile_traits(index: int) -> Array:
	var traits: Array = Balance.REGIONS[tile_region(index)]["traits"].duplicate()
	if index < Balance.BEARD_START and index >= Balance.HEART_PLAINS_START:
		traits.append_array(Balance.HEART_PLAINS_TRAITS)
	if valley == "rain":
		# It always rains in the Rainy Hollow: nowhere is sunny or dry.
		var rainy: Array = []
		for trait_id in traits:
			var swapped: String = Balance.RAIN_TRAIT_SWAPS.get(trait_id, trait_id)
			if not rainy.has(swapped):
				rainy.append(swapped)
		return rainy
	return traits


## How much faster or slower a plant grows on this patch because of what it is like.
func place_speed(tile_index: int, plant_id: String) -> float:
	var speed := 1.0
	var traits := tile_traits(tile_index)
	for trait_id in Balance.PLANTS[plant_id].get("likes", []):
		if traits.has(trait_id):
			speed *= Balance.PLACE_LIKE_SPEED
	for trait_id in Balance.PLANTS[plant_id].get("hates", []):
		if traits.has(trait_id):
			speed *= Balance.PLACE_HATE_SPEED
	return speed


## Extra lines for the prompt about a plant on a patch: its special habit, and any
## help it is getting from the patches beside it.
func plant_notes(tile_index: int, plant_id: String) -> Array:
	var notes: Array = []
	var feeling := place_feeling(tile_index, plant_id)
	if feeling != "":
		notes.append("It " + feeling)
	var info: Dictionary = Balance.PLANTS[plant_id]
	if info.get("thirsty", false):
		if tiles[tile_index]["water"] > 0.0:
			notes.append("Thirsty: growing while the soil is wet")
		else:
			notes.append("Thirsty: it will not grow until the soil is watered")
	if info.get("regrow", 0.0) > 0.0:
		notes.append("A bush: it fruits again after each picking")
	if info.get("twin", false):
		notes.append("Twin pods: each picking gives one extra")
	if info.get("cheer", 0.0) > 0.0:
		notes.append("Funny food: cheers the giant up %d times as much" % int(round(float(info["cheer"]) / Balance.MOOD_PER_ITEM)))
	if info.get("helps_neighbours", false):
		notes.append("A good neighbour: patches beside it grow %d%% faster" % int(Balance.NEIGHBOUR_HELP * 100.0))
	var help := neighbour_speed(tile_index)
	if help > 1.0:
		notes.append("Hum Clover next door: grows x%.2f" % help)
	return notes


## The patches right next to this one (left, right, in front, behind) in its region.
func neighbours(index: int) -> Array:
	var columns := 6
	var first := 0
	var last: int = Balance.BEARD_START - 1
	if is_belly_tile(index):
		columns = 4
		first = Balance.BELLY_START
		last = TOTAL_TILES - 1
	elif is_beard_tile(index):
		columns = 4
		first = Balance.BEARD_START
		last = Balance.BELLY_START - 1
	var local := index - first
	var found: Array = []
	if local % columns > 0:
		found.append(index - 1)
	if local % columns < columns - 1:
		found.append(index + 1)
	for other in [index - columns, index + columns]:
		if other >= first and other <= last:
			found.append(other)
	# The Heart Plains are a separate block of ground from the main meadow.
	var kept: Array = []
	for other in found:
		var same_block: bool = index >= Balance.BEARD_START or (
			(other >= Balance.HEART_PLAINS_START) == (index >= Balance.HEART_PLAINS_START))
		if same_block and is_tile_unlocked(other):
			kept.append(other)
	return kept


## How much faster a patch grows because of helpful plants beside it.
func neighbour_speed(index: int) -> float:
	var helpers := 0
	for other in neighbours(index):
		var plant_id: String = tiles[other]["plant"]
		if plant_id != "" and Balance.PLANTS[plant_id].get("helps_neighbours", false):
			helpers += 1
	return 1.0 + Balance.NEIGHBOUR_HELP * mini(helpers, Balance.NEIGHBOUR_HELP_MAX)


## A few plain words on how a plant feels about a patch, for the prompt.
## For example "loves it here (shady, damp): grows x1.96".
func place_feeling(tile_index: int, plant_id: String) -> String:
	var traits := tile_traits(tile_index)
	var liked: Array = []
	var hated: Array = []
	for trait_id in Balance.PLANTS[plant_id].get("likes", []):
		if traits.has(trait_id):
			liked.append(Balance.TRAIT_WORDS[trait_id])
	for trait_id in Balance.PLANTS[plant_id].get("hates", []):
		if traits.has(trait_id):
			hated.append("too " + Balance.TRAIT_WORDS[trait_id])
	var speed := place_speed(tile_index, plant_id)
	if liked.is_empty() and hated.is_empty():
		return ""
	var mood := "likes it here"
	if speed >= 1.8:
		mood = "loves it here"
	elif speed < 1.0:
		mood = "sulks here"
	elif not hated.is_empty():
		mood = "is unsure here"
	return "%s (%s): grows x%.1f" % [mood, ", ".join(liked + hated), speed]


## Which region a soil patch belongs to (see Balance.REGIONS).
func tile_region(index: int) -> String:
	if is_belly_tile(index):
		return "belly"
	return "beard" if is_beard_tile(index) else "back"


func is_region_open(region: String) -> bool:
	if region == "belly":
		return stage >= Balance.BELLY_STAGE
	return region != "beard" or has_upgrade("beard_comb")


## The crop the seed bird sows in a region, or "" if it is resting.
func bird_crop(region: String) -> String:
	var crop: String = bird_crops.get(region, "")
	return crop if Balance.PLANTS.has(crop) and is_seed_unlocked(crop) else ""


## The crops a seed bird could sow in a region: seeds you own that grow there.
func bird_choices(region: String) -> Array:
	var choices: Array = [""]
	for plant_id in Balance.PLANT_ORDER:
		var home: String = Balance.PLANTS[plant_id].get("region", "")
		if is_seed_unlocked(plant_id) and (home == "" or home == region):
			choices.append(plant_id)
	return choices


## The job of the beetle with this number (0 is the first beetle you bought).
func beetle_job(beetle_index: int) -> String:
	if beetle_index < beetle_jobs.size() and Balance.BEETLE_JOBS.has(beetle_jobs[beetle_index]):
		return beetle_jobs[beetle_index]
	return "pick"


## How many different foods the giant has eaten recently.
func variety_count() -> int:
	return recent_foods.size()

## The growth multiplier for a varied diet.
func variety_bonus() -> float:
	var index := mini(variety_count(), Balance.VARIETY_BONUS.size() - 1)
	return Balance.VARIETY_BONUS[index]

func inventory(actor_id: int) -> Array:
	if not inventories.has(actor_id):
		inventories[actor_id] = []
	return inventories[actor_id]

func capacity(actor_id: int) -> int:
	if actor_id >= FIRST_MOTH_ID:
		return Balance.MOTH_CARRY
	if actor_id >= FIRST_SNAIL_ID:
		return Balance.SNAIL_CARRY
	if actor_id == CHUTE_ID or actor_id >= FIRST_BELT_ID:
		return 9999
	if actor_id >= FIRST_BIRD_ID:
		return 0   # birds carry seeds, not food
	if actor_id >= FIRST_BEETLE_ID:
		return Balance.CARRY_BEETLE + Balance.BEETLE_CARRY_PER_PACK * upgrade_count("beetle_packs")
	var extra := int(bank_amount("deep_pockets"))
	if has_upgrade("tower_pack"):
		return Balance.CARRY_TOWER + extra
	if has_upgrade("basket"):
		return Balance.CARRY_BASKET + extra
	return Balance.CARRY_HANDS + extra

func is_full(actor_id: int) -> bool:
	return inventory(actor_id).size() >= capacity(actor_id)

## How much a craved food is multiplied by. Starts at double and rises with the streak.
func craving_bonus() -> float:
	var base: float = Balance.DISH_CRAVING_BONUS if Balance.is_dish(craving) else Balance.CRAVING_BONUS
	return base + Balance.CRAVING_STREAK_STEP * craving_streak

## How many of the craved food it takes to meet the craving.
func craving_need() -> int:
	return Balance.DISH_CRAVING_NEED if Balance.is_dish(craving) else Balance.CRAVING_NEED

func is_craving_met() -> bool:
	return craving_fed >= craving_need()

## The dishes that can be cooked with the seeds the player owns.
func cookable_dishes() -> Array:
	var found: Array = []
	if not has_upgrade("cooking_pot"):
		return found
	for dish_id in Balance.DISH_ORDER:
		var ok := true
		for plant_id in Balance.DISHES[dish_id]["needs"]:
			if not is_seed_unlocked(plant_id):
				ok = false
		if ok:
			found.append(dish_id)
	return found

## What to call the craved food. A dish that has not been found yet keeps its secret.
func craving_name() -> String:
	if craving == "":
		return ""
	if Balance.is_dish(craving) and not known_dishes.has(craving):
		return "%s (a dish you have not found)" % Balance.item(craving)["word"]
	return Balance.item_name(craving)

## How much growth a pile of food is worth right now (cravings pay extra).
## True if this food answers the giant's craving. A Pickle Jar answers any craving.
func is_craved(item_id: String) -> bool:
	if craving == "":
		return false
	return item_id == craving or Balance.item(item_id).get("wild", false)

func growth_value(items: Array) -> float:
	var total := 0.0
	for plant_id in items:
		var value: float = Balance.item(plant_id)["growth"]
		if is_craved(plant_id):
			value *= craving_bonus()
		total += value
	return total * variety_bonus() * (1.0 + bank_amount("big_appetite"))

func sell_value(items: Array) -> int:
	var total := 0
	for plant_id in items:
		total += int(Balance.item(plant_id)["sell"])
	if has_upgrade("market_day"):
		total = int(round(total * Balance.MARKET_DAY_BONUS))
	return total


# ----------------------------------------------------------------- requests --
# Every action in the game goes through one of these.

func request_plant(actor_id: int, tile_index: int, plant_id: String) -> bool:
	if not _tile_ok(tile_index) or not is_seed_unlocked(plant_id):
		return false
	var tile: Dictionary = tiles[tile_index]
	if tile["plant"] != "":
		return false
	if why_not_plant(tile_index, plant_id) != "":
		return false
	tile["plant"] = plant_id
	tile["progress"] = 0.0
	stats["planted"] += 1
	if actor_id == PLAYER_ID:
		Sfx.play("plant")
	tile_changed.emit(tile_index)
	changed.emit()
	return true


func request_water(actor_id: int, tile_index: int) -> bool:
	if not _tile_ok(tile_index):
		return false
	if actor_id == PLAYER_ID and not has_upgrade("watering_can"):
		return false   # beetles bring their own tiny can
	tiles[tile_index]["water"] = Balance.WATER_TIME
	if actor_id == PLAYER_ID:
		Sfx.play("water")
	tile_changed.emit(tile_index)
	return true


func request_harvest(actor_id: int, tile_index: int) -> bool:
	if not _tile_ok(tile_index):
		return false
	var tile: Dictionary = tiles[tile_index]
	if tile["plant"] == "" or tile["progress"] < 1.0:
		return false
	var bag := inventory(actor_id)
	var room := capacity(actor_id) - bag.size()
	if room <= 0:
		if actor_id == PLAYER_ID:
			toast.emit("Your hands are full. Feed the giant or sell at the stall.")
			Sfx.play("error")
		return false
	var amount := 2 if has_upgrade("trowel") else 1
	if is_tile_loose(tile_index):
		amount += Balance.HICCUP_BONUS   # shaken loose by a hiccup: a bonus harvest
	if Balance.PLANTS[tile["plant"]].get("twin", false):
		amount += 1                      # two pods on every stalk
	for i in mini(amount, room):
		bag.append(tile["plant"])
	var regrow: float = Balance.PLANTS[tile["plant"]].get("regrow", 0.0)
	if regrow > 0.0:
		tile["progress"] = regrow   # a bush stays put and fruits again
	else:
		tile["plant"] = ""
		tile["progress"] = 0.0
	tile["loose"] = 0.0
	tile["fertility"] = minf(1.0, tile["fertility"] + Balance.FERTILITY_PER_HARVEST)
	stats["harvested"] += 1
	if actor_id == PLAYER_ID:
		Sfx.play("harvest")
	tile_changed.emit(tile_index)
	changed.emit()
	return true


## Drops everything the actor carries into the top of the vine chute.
## Returns how many items went in.
func request_chute(actor_id: int) -> int:
	if not has_upgrade("vine_chute"):
		return 0
	var bag := inventory(actor_id)
	var count := bag.size()
	for i in count:
		# Each item sets off a moment after the one before, so they roll in a line.
		chute_items.append({"plant": bag[i], "time_left": Balance.CHUTE_TIME + 0.25 * i})
	bag.clear()
	if count > 0:
		if actor_id == PLAYER_ID:
			Sfx.play("plant")
		changed.emit()
	return count


## Tells a region's seed bird what to sow. Pass "next" to move on to the next choice.
func request_set_bird_crop(actor_id: int, region: String, plant_id: String = "next") -> bool:
	if not has_upgrade("seed_bird") or not Balance.REGIONS.has(region):
		return false
	var choices := bird_choices(region)
	if plant_id == "next":
		plant_id = choices[(choices.find(bird_crop(region)) + 1) % choices.size()]
	if not choices.has(plant_id):
		return false
	bird_crops[region] = plant_id
	if actor_id == PLAYER_ID:
		var place: String = Balance.REGIONS[region]["name"]
		if plant_id == "":
			toast.emit("The %s seed bird is resting." % place)
		else:
			toast.emit("The %s seed bird now sows %s on every empty patch." % [place, Balance.PLANTS[plant_id]["name"]])
		Sfx.play("click")
	changed.emit()
	return true


## Gives a beetle a new job. Pass "" to move it on to the next job in the list.
func request_set_beetle_job(actor_id: int, beetle_index: int, job: String = "") -> bool:
	if beetle_index < 0 or beetle_index >= upgrade_count("beetle"):
		return false
	if job == "":
		var order: Array = Balance.BEETLE_JOB_ORDER
		job = order[(order.find(beetle_job(beetle_index)) + 1) % order.size()]
	if not Balance.BEETLE_JOBS.has(job):
		return false
	while beetle_jobs.size() <= beetle_index:
		beetle_jobs.append("pick")
	beetle_jobs[beetle_index] = job
	if actor_id == PLAYER_ID:
		var info: Dictionary = Balance.BEETLE_JOBS[job]
		toast.emit("%s is now a %s: %s." % [
			Balance.BEETLE_NAMES[beetle_index % Balance.BEETLE_NAMES.size()], info["name"], info["desc"]])
		Sfx.play("click")
	beetle_job_changed.emit(beetle_index)
	changed.emit()
	return true


## Tugs the nose hair. The giant sneezes and blows the actor up to the garden.
func request_sneeze(actor_id: int) -> bool:
	if sneeze_wait > 0.0:
		if actor_id == PLAYER_ID:
			toast.emit("The nose is still twitching. Give it a moment.")
			Sfx.play("error")
		return false
	sneeze_wait = Balance.SNEEZE_COOLDOWN + Balance.SNEEZE_WINDUP + Balance.SNEEZE_FLIGHT
	stats["sneezes"] = int(stats.get("sneezes", 0)) + 1
	sneezed.emit(actor_id)
	return true


## Puts a chest down at a spot in the world.
func request_place_chest(actor_id: int, spot: Vector3, giant_size: float) -> bool:
	if chests_in_pocket() <= 0:
		return false
	for i in unlocked_tiles():
		var tile_spot := GiantShape.tile_position(i, giant_size)
		if Vector2(spot.x - tile_spot.x, spot.z - tile_spot.z).length() < Balance.CHEST_KEEP_CLEAR \
				and absf(spot.y - tile_spot.y) < 3.0:
			if actor_id == PLAYER_ID:
				toast.emit("Too close to a soil patch. Step back a little.")
				Sfx.play("error")
			return false
	var p := spot / giant_size
	chests.append({"x": p.x, "y": p.y, "z": p.z, "items": []})
	Sfx.play("plant")
	changed.emit()
	return true


## Picks an empty chest back up so it can be put somewhere else.
func request_pickup_chest(actor_id: int, chest_index: int) -> bool:
	if chest_index < 0 or chest_index >= chests.size():
		return false
	if not chests[chest_index]["items"].is_empty():
		if actor_id == PLAYER_ID:
			toast.emit("Empty the chest before picking it up.")
			Sfx.play("error")
		return false
	# Any vine belt tied to this chest comes up with it, and later chests move up one.
	for i in range(belts.size() - 1, -1, -1):
		for end_name in ["from", "to"]:
			var end: Dictionary = belts[i][end_name]
			if end["kind"] == "chest" and end["index"] == chest_index:
				_remove_belt(i)
				break
	for belt in belts:
		for end_name in ["from", "to"]:
			if belt[end_name]["kind"] == "chest" and belt[end_name]["index"] > chest_index:
				belt[end_name]["index"] -= 1
	chests.remove_at(chest_index)
	Sfx.play("harvest")
	changed.emit()
	return true


## Moves what the actor carries into a chest, as much as fits.
func request_store(actor_id: int, chest_index: int) -> int:
	if chest_index < 0 or chest_index >= chests.size():
		return 0
	var bag := inventory(actor_id)
	var items: Array = chests[chest_index]["items"]
	var moved := 0
	while not bag.is_empty() and items.size() < chest_capacity():
		items.append(bag.pop_back())
		moved += 1
	if moved > 0:
		Sfx.play("plant")
		changed.emit()
	elif actor_id == PLAYER_ID:
		toast.emit("The chest is full.")
		Sfx.play("error")
	return moved


## Takes food out of a chest until the actor's hands are full.
## Food the giant is craving comes out first.
func request_take(actor_id: int, chest_index: int) -> int:
	if chest_index < 0 or chest_index >= chests.size():
		return 0
	var bag := inventory(actor_id)
	var items: Array = chests[chest_index]["items"]
	var moved := 0
	while not items.is_empty() and bag.size() < capacity(actor_id):
		var pick := items.rfind(craving) if craving != "" else -1
		if pick < 0:
			pick = items.size() - 1
		bag.append(items[pick])
		items.remove_at(pick)
		moved += 1
	if moved > 0:
		Sfx.play("harvest")
		changed.emit()
	return moved


## Feeds everything the actor carries to the giant. Returns the growth gained.
func request_feed(actor_id: int) -> float:
	var bag := inventory(actor_id)
	if bag.is_empty():
		return 0.0
	var items := bag.duplicate()
	# This meal counts toward variety straight away.
	var bonus_before := variety_bonus()
	for plant_id in items:
		recent_foods[plant_id] = Balance.VARIETY_MEMORY
	if variety_bonus() > bonus_before:
		toast.emit("A varied diet! +%d%% growth while it lasts." % int(round((variety_bonus() - 1.0) * 100.0)))
	var gained := growth_value(items)
	bag.clear()
	growth += gained
	for plant_id in items:
		# Some food is funnier than other food ("cheer").
		var cheer: float = Balance.item(plant_id).get("cheer", Balance.MOOD_PER_ITEM)
		if is_craved(plant_id):
			contentment += maxf(cheer, Balance.MOOD_PER_CRAVED_ITEM)
		else:
			contentment += cheer
	contentment = minf(1.0, contentment)
	stats["fed"] += items.size()
	fed.emit(actor_id, items, gained)
	var craved_count := 0
	for plant_id in items:
		if is_craved(plant_id):
			craved_count += 1
	if craved_count > 0:
		var was_met := is_craving_met()
		craving_fed += craved_count
		if is_craving_met() and not was_met:
			craving_streak = mini(craving_streak + 1, Balance.CRAVING_STREAK_CAP)
			contentment = minf(1.0, contentment + (Balance.MOOD_FOR_MEETING_DISH_CRAVING
				if Balance.is_dish(craving) else Balance.MOOD_FOR_MEETING_CRAVING))
			toast.emit("Craving met! Streak %d: cravings now pay x%.2f." % [craving_streak, craving_bonus()])
			Sfx.play("buy")
			craving_met.emit()
		elif not was_met:
			toast.emit("Just what it was dreaming of! %d more to meet the craving." % (
				craving_need() - craving_fed))
	# Did that fill the stage? (A really big meal can fill more than one.)
	var stage_before := stage
	while not is_final_stage() and growth >= stage_goal():
		growth -= stage_goal()
		stage += 1
	if stage != stage_before:
		stage_changed.emit(stage)
		save_game()
	# The very last bar: fill it and the giant wakes up.
	if is_final_stage() and not woken and growth >= Balance.WAKE_GOAL:
		woken = true
		wakes += 1
		last_wake_seeds = wake_reward()
		bank_seeds += last_wake_seeds
		save_bank()
		save_game()
		woke.emit()
	changed.emit()
	return gained


## Sells everything the actor carries at the tinyfolk stall. Returns coins earned.
func request_sell(actor_id: int) -> int:
	var bag := inventory(actor_id)
	if bag.is_empty():
		return 0
	var earned := sell_value(bag)
	stats["sold"] += bag.size()
	bag.clear()
	coins += earned
	Sfx.play("coin")
	changed.emit()
	return earned


func request_buy(_actor_id: int, upgrade_id: String) -> bool:
	if not Balance.UPGRADES.has(upgrade_id) or not can_buy_more(upgrade_id):
		return false
	if stage < int(Balance.UPGRADES[upgrade_id]["min_stage"]):
		return false
	if village_done < int(Balance.UPGRADES[upgrade_id].get("favour", 0)):
		return false
	var needed: String = Balance.UPGRADES[upgrade_id].get("needs", "")
	if needed != "" and not has_upgrade(needed):
		toast.emit("You need the %s first." % Balance.UPGRADES[needed]["name"])
		Sfx.play("error")
		return false
	var cost := upgrade_cost(upgrade_id)
	if coins < cost:
		Sfx.play("error")
		return false
	coins -= cost
	upgrades[upgrade_id] = upgrade_count(upgrade_id) + 1
	Sfx.play("buy")
	toast.emit("Bought: %s" % Balance.UPGRADES[upgrade_id]["name"])
	changed.emit()
	save_game()
	return true


# ------------------------------------------------------------------- ticking --

func _tick_garden(delta: float) -> void:
	var sprinklers := has_upgrade("sprinkler")
	for i in unlocked_tiles():
		var tile: Dictionary = tiles[i]
		if sprinklers or is_always_wet(i):
			tile["water"] = Balance.WATER_TIME
		elif tile["water"] > 0.0:
			tile["water"] = maxf(0.0, tile["water"] - delta)
		if tile.get("loose", 0.0) > 0.0:
			tile["loose"] = maxf(0.0, tile["loose"] - delta)
		if tile["plant"] == "" or tile["progress"] >= 1.0:
			continue
		var speed: float = 1.0 / float(Balance.PLANTS[tile["plant"]]["grow_time"])
		if tile["water"] > 0.0:
			speed *= Balance.WATER_SPEED
		speed *= 1.0 + Balance.FERTILITY_SPEED_BONUS * tile["fertility"]
		speed *= mood_speed()
		speed *= place_speed(i, tile["plant"]) * neighbour_speed(i)
		if Balance.PLANTS[tile["plant"]].get("thirsty", false) and tile["water"] <= 0.0:
			continue   # a thirsty plant waits for water
		tile["progress"] = minf(1.0, tile["progress"] + speed * delta)
		if tile["progress"] >= 1.0:
			tile_changed.emit(i)


func _tick_craving(delta: float) -> void:
	if craving != "":
		craving_time_left -= delta
		if craving_time_left <= 0.0:
			if not is_craving_met():
				if craving_streak > 0:
					toast.emit("The craving passed. Streak lost.")
				craving_streak = 0
				craving_missed.emit()
			craving = ""
			craving_fed = 0
			craving_changed.emit()
		return
	if stats["fed"] < 4:
		return  # Let a new player settle in first.
	_next_craving_in -= delta
	if _next_craving_in <= 0.0:
		var options: Array = []
		for plant_id in Balance.PLANT_ORDER:
			if is_seed_unlocked(plant_id):
				options.append(plant_id)
		craving = options.pick_random()
		var dishes := cookable_dishes()
		if not dishes.is_empty() and randf() < Balance.DISH_CRAVING_CHANCE:
			craving = dishes.pick_random()
		craving_fed = 0
		craving_time_left = Balance.DISH_CRAVING_LENGTH if Balance.is_dish(craving) else Balance.CRAVING_LENGTH
		_next_craving_in = randf_range(Balance.CRAVING_GAP_MIN, Balance.CRAVING_GAP_MAX)
		craving_changed.emit()


func _tick_mood(delta: float) -> void:
	if stats["fed"] == 0:
		return  # The mood only starts drifting once the giant has had a first taste.
	contentment = maxf(0.0, contentment - Balance.MOOD_LOSS_PER_MINUTE / 60.0 * delta)
	# One warning rumble each time the mood sinks low. It re-arms once the giant cheers up.
	if contentment < Balance.MOOD_RUMBLE_BELOW and _rumble_ready:
		_rumble_ready = false
		belly_rumbled.emit()
		toast.emit("The giant's belly rumbles. It is getting grumpy, and plants grow slower.")
	elif contentment > Balance.MOOD_RUMBLE_BELOW + 0.1:
		_rumble_ready = true


## Food in the vine chute rolls down, and is eaten when it reaches the bottom.
# ------------------------------------------------------------ more helpers --

## The garden a snail tends. A snail with no orders picks the first open one.
func snail_region(index: int) -> String:
	if index < snail_regions.size():
		var chosen: String = snail_regions[index]
		if chosen == "" or (Balance.SNAIL_REGIONS.has(chosen) and is_region_open(chosen)):
			return chosen
	for region in Balance.SNAIL_REGIONS:
		if is_region_open(region):
			return region
	return ""


## Moves a snail on to the next ground garden, or to a rest.
func request_set_snail_region(actor_id: int, index: int) -> bool:
	if index < 0 or index >= upgrade_count("snail"):
		return false
	var choices: Array = []
	for region in Balance.SNAIL_REGIONS:
		if is_region_open(region):
			choices.append(region)
	choices.append("")
	var next: String = choices[(choices.find(snail_region(index)) + 1) % choices.size()]
	while snail_regions.size() <= index:
		snail_regions.append(snail_region(snail_regions.size()))
	snail_regions[index] = next
	if actor_id == PLAYER_ID:
		toast.emit("%s will %s." % [Balance.SNAIL_NAMES[index % Balance.SNAIL_NAMES.size()],
			"have a rest" if next == "" else "tend the %s" % Balance.REGIONS[next]["name"]])
		Sfx.play("click")
	changed.emit()
	return true


## Takes up to `room` finished dishes from the pot or a village kitchen for a moth.
## `source` is "pot" or a kitchen id. Returns what was taken.
func request_courier_take(actor_id: int, source: String) -> int:
	var ready: Array = pot_ready if source == "pot" else kitchen(source)["ready"]
	var bag := inventory(actor_id)
	var taken := 0
	while not ready.is_empty() and bag.size() < capacity(actor_id):
		bag.append(ready.pop_back())
		taken += 1
	if taken > 0:
		changed.emit()
	return taken


## Where finished dishes are waiting with no vine belt to carry them: "pot", a
## kitchen id, or "" if there is nothing for a moth to fetch.
func courier_source() -> String:
	var best := ""
	var most := 0
	if pot_ready.size() > most and belt_from({"kind": "pot", "index": 0}) < 0:
		best = "pot"
		most = pot_ready.size()
	for id in open_kitchens():
		var count: int = kitchen(id)["ready"].size()
		if count > most and belt_from({"kind": "kitchen", "index": Balance.KITCHEN_ORDER.find(id)}) < 0:
			best = id
			most = count
	return best


# ------------------------------------------------------- specialist kitchens --

## The kitchens whose cook has moved in, in a fixed order.
func open_kitchens() -> Array:
	var found: Array = []
	for id in Balance.KITCHEN_ORDER:
		if has_upgrade(Balance.KITCHENS[id]["upgrade"]):
			found.append(id)
	return found


## One kitchen's contents. Made empty the first time it is asked for.
func kitchen(id: String) -> Dictionary:
	if not kitchens.has(id):
		kitchens[id] = {"items": [], "cooking": {}, "ready": [], "order": ""}
	return kitchens[id]


## Where a kitchen stands, for a size-1 giant.
func kitchen_position(id: String) -> Vector3:
	return Balance.KITCHENS[id]["spot"]


## The dishes this kitchen could make right now: its own kind, found by the player.
func kitchen_dishes(id: String) -> Array:
	var found: Array = []
	for dish_id in Balance.KITCHENS[id]["dishes"]:
		if Balance.KITCHENS[id].get("takes_dishes", false):
			# A feast can be laid once every dish in it has been found.
			var all_known := true
			for part in Balance.DISHES[dish_id]["needs"]:
				if not known_dishes.has(part):
					all_known = false
			if all_known:
				found.append(dish_id)
		elif known_dishes.has(dish_id) or Balance.DISHES[dish_id].get("wild", false):
			found.append(dish_id)
	return found


## The dish a kitchen is set to make, or "" (the pickler needs no order).
func kitchen_order(id: String) -> String:
	var order: String = kitchen(id)["order"]
	return order if kitchen_dishes(id).has(order) else ""


## Would this kitchen take this plant, counting what is already on its way there?
func kitchen_accepts(id: String, item_id: String, on_the_way: Array) -> bool:
	if not has_upgrade(Balance.KITCHENS[id]["upgrade"]):
		return false
	if Balance.is_dish(item_id) != Balance.KITCHENS[id].get("takes_dishes", false):
		return false
	var held: Array = kitchen(id)["items"]
	if id == "pickler":
		return held.size() + on_the_way.size() < Balance.KITCHEN_CAPACITY
	var order := kitchen_order(id)
	if order == "":
		return false
	var needs: Array = Balance.DISHES[order]["needs"]
	var share: int = Balance.KITCHEN_CAPACITY / needs.size()
	return needs.has(item_id) and held.count(item_id) + on_the_way.count(item_id) < share


## How many of the things the actor carries this kitchen would take.
func kitchen_room_for(actor_id: int, id: String) -> int:
	var going: Array = []
	for item_id in inventory(actor_id):
		if kitchen_accepts(id, item_id, going):
			going.append(item_id)
	return going.size()


func request_kitchen_add(actor_id: int, id: String) -> int:
	var bag := inventory(actor_id)
	var held: Array = kitchen(id)["items"]
	var added := 0
	for item_id in bag.duplicate():
		if kitchen_accepts(id, item_id, []):
			held.append(item_id)
			bag.erase(item_id)
			added += 1
	if added > 0:
		if actor_id == PLAYER_ID:
			Sfx.play("plant")
		changed.emit()
	return added


func request_kitchen_take(actor_id: int, id: String) -> int:
	var bag := inventory(actor_id)
	var ready: Array = kitchen(id)["ready"]
	var taken := 0
	while not ready.is_empty() and bag.size() < capacity(actor_id):
		bag.append(ready.pop_back())
		taken += 1
	if taken > 0:
		if actor_id == PLAYER_ID:
			Sfx.play("harvest")
		changed.emit()
	return taken


## Moves a kitchen on to the next dish it knows. Plants it no longer needs stay in
## its store and are used when their dish comes round again.
func request_kitchen_order(actor_id: int, id: String) -> bool:
	var choices := kitchen_dishes(id)
	if id == "pickler":
		return false
	if choices.is_empty():
		if actor_id == PLAYER_ID:
			if Balance.KITCHENS[id].get("takes_dishes", false):
				toast.emit("No feast can be laid yet. Find every dish that goes into one first.")
			else:
				toast.emit("Find one of %s's dishes in the cooking pot first. It only makes dishes you know." % Balance.KITCHENS[id]["name"])
		return false
	var next: String = choices[(choices.find(kitchen_order(id)) + 1) % choices.size()]
	kitchen(id)["order"] = next
	if actor_id == PLAYER_ID:
		toast.emit("%s will make %s." % [Balance.KITCHENS[id]["name"].capitalize(), Balance.item_name(next)])
		Sfx.play("click")
	changed.emit()
	return true


## What a kitchen's cook is doing, in a few words, for its sign.
func kitchen_status(id: String) -> String:
	var k := kitchen(id)
	if not k["cooking"].is_empty():
		return "Making %s" % Balance.item_name(k["cooking"]["dish"])
	if k["ready"].size() >= Balance.KITCHEN_SHELF:
		return "Shelf full: collect the dishes"
	if id == "pickler":
		return "Waiting for %d of any one plant" % Balance.PICKLE_NEEDS
	var order := kitchen_order(id)
	if order == "":
		return "No order yet (press R)"
	for plant_id in Balance.DISHES[order]["needs"]:
		if not k["items"].has(plant_id):
			return "%s: waiting for %s" % [Balance.item_name(order), Balance.item_name(plant_id)]
	return "Getting ready..."


func _tick_kitchens(delta: float) -> void:
	for id in open_kitchens():
		var k := kitchen(id)
		var info: Dictionary = Balance.KITCHENS[id]
		if not k["cooking"].is_empty():
			k["cooking"]["time_left"] -= delta
			if k["cooking"]["time_left"] <= 0.0:
				var made: int = int(k["cooking"]["portions"]) + int(info["extra"])
				for i in made:
					k["ready"].append(k["cooking"]["dish"])
				dish_counts[k["cooking"]["dish"]] = dish_count(k["cooking"]["dish"]) + made
				k["cooking"] = {}
				changed.emit()
			continue
		if k["ready"].size() >= Balance.KITCHEN_SHELF:
			continue
		var held: Array = k["items"]
		var dish_id := ""
		var portions := 0
		if id == "pickler":
			# Any plant it has three of goes in the barrel.
			for plant_id in held:
				if held.count(plant_id) >= Balance.PICKLE_NEEDS:
					dish_id = "pickle_jar"
					portions = mini(int(info["batch"]), held.count(plant_id) / Balance.PICKLE_NEEDS)
					for i in portions * Balance.PICKLE_NEEDS:
						held.erase(plant_id)
					break
		else:
			dish_id = kitchen_order(id)
			if dish_id != "":
				portions = int(info["batch"])
				for plant_id in Balance.DISHES[dish_id]["needs"]:
					portions = mini(portions, held.count(plant_id))
				for plant_id in Balance.DISHES[dish_id]["needs"]:
					for i in portions:
						held.erase(plant_id)
		if dish_id != "" and portions > 0:
			k["cooking"] = {"dish": dish_id, "portions": portions,
				"time_left": (Balance.POT_TIME + Balance.POT_TIME_PER_PORTION * (portions - 1)) * float(info["time"])}
			changed.emit()


# ------------------------------------------------------------------ village --

## How many huts the village has. It grows with the giant.
func village_size() -> int:
	return Balance.VILLAGE_HUTS[mini(stage, Balance.VILLAGE_HUTS.size() - 1)]


## Coins the villagers pay when the whole request has been handed over.
func village_reward() -> int:
	if village_request.is_empty():
		return 0
	var each: int = int(Balance.item(village_request["item"])["sell"])
	return int(round(each * int(village_request["need"]) * Balance.VILLAGE_PAY))


## Thinks up a new request: something the player can already grow or cook.
func _new_village_request() -> void:
	var options: Array = []
	for plant_id in Balance.PLANT_ORDER:
		if is_seed_unlocked(plant_id):
			options.append(plant_id)
	for dish_id in known_dishes:
		options.append(dish_id)
		options.append(dish_id)   # dishes come up twice as often as any one plant
	var item_id: String = options.pick_random()
	if not village_request.is_empty() and options.size() > 1:
		while item_id == village_request["item"]:
			item_id = options.pick_random()
	# Cheap things are wanted by the armful, dear things by the handful.
	var worth: float = float(Balance.item(item_id)["sell"])
	var need := clampi(int(round(60.0 / maxf(worth, 1.0))), 2, 12)
	if Balance.is_dish(item_id):
		need = clampi(need, 2, 4)
	village_request = {"who": Balance.VILLAGER_NAMES.pick_random(), "item": item_id, "need": need, "given": 0}
	changed.emit()


## Hands over whatever the actor carries that the villagers asked for.
func request_village_give(actor_id: int) -> int:
	if village_request.is_empty():
		return 0
	var bag := inventory(actor_id)
	var given := 0
	while village_request["given"] < village_request["need"] and bag.has(village_request["item"]):
		bag.erase(village_request["item"])
		village_request["given"] += 1
		given += 1
	if given == 0:
		return 0
	if village_request["given"] >= village_request["need"]:
		var reward := village_reward()
		coins += reward
		village_done += 1
		toast.emit("%s is delighted! +%d coins. Requests filled: %d." % [village_request["who"], reward, village_done])
		for id in Balance.UPGRADE_ORDER:
			if int(Balance.UPGRADES[id].get("favour", 0)) == village_done:
				toast.emit("The villagers brought something new to the stall: %s." % Balance.UPGRADES[id]["name"])
		Sfx.play("coin")
		_new_village_request()
	elif actor_id == PLAYER_ID:
		Sfx.play("harvest")
	changed.emit()
	return given


## Asks the villagers for a different request, if you have not asked too lately.
func request_village_skip(actor_id: int) -> bool:
	if village_size() <= 0 or village_request.is_empty():
		return false
	if village_skip_wait > 0.0:
		if actor_id == PLAYER_ID:
			toast.emit("The villagers are still making up their minds. Ask again in %d seconds." % int(ceil(village_skip_wait)))
		return false
	village_skip_wait = Balance.VILLAGE_SKIP_WAIT
	_new_village_request()
	if actor_id == PLAYER_ID:
		Sfx.play("click")
	return true


func _tick_village(delta: float) -> void:
	village_skip_wait = maxf(0.0, village_skip_wait - delta)
	if village_size() > 0 and village_request.is_empty():
		_new_village_request()


# -------------------------------------------------------------- vine belts --

func belts_in_pocket() -> int:
	return upgrade_count("vine_belt") - belts.size()


## Where one end of a belt is, for a size-1 giant (multiply by the giant's size).
func belt_point(end: Dictionary) -> Vector3:
	match end["kind"]:
		"chest":
			var chest: Dictionary = chests[end["index"]]
			return Vector3(chest["x"], chest["y"], chest["z"]) + Vector3(0.0, 0.9, 0.0)
		"pot":
			return GiantShape.pot_position(1.0) + Vector3(0.0, 2.5, 0.0)
		"chute":
			return GiantShape.on_surface(GiantShape.CHUTE_TOP, 1.0) + Vector3(0.0, 1.5, 0.0)
		"kitchen":
			return kitchen_position(Balance.KITCHEN_ORDER[end["index"]]) + Vector3(0.0, 1.7, 0.0)
	return GiantShape.BELT_MOUTH_SPOT


func belt_length(belt: Dictionary) -> float:
	return belt_point(belt["from"]).distance_to(belt_point(belt["to"]))


## Seconds one item takes to ride the whole belt.
func belt_time(belt: Dictionary) -> float:
	return maxf(1.0, belt_length(belt) / Balance.BELT_SPEED)


func same_end(a: Dictionary, b: Dictionary) -> bool:
	return a.get("kind", "") == b.get("kind", "?") and int(a.get("index", 0)) == int(b.get("index", 0))


## The belt that starts at this spot, or -1. Each chest and the pot can have one.
func belt_from(end: Dictionary) -> int:
	for i in belts.size():
		if same_end(belts[i]["from"], end):
			return i
	return -1


func end_name(end: Dictionary) -> String:
	match end.get("kind", ""):
		"chest":
			return "a chest"
		"pot":
			return "the cooking pot"
		"chute":
			return "the vine chute"
		"kitchen":
			return Balance.KITCHENS[Balance.KITCHEN_ORDER[end["index"]]]["name"]
	return "the mouth"


## Lays a belt from a chest or the pot to the pot, the mouth, a chest or the chute.
func request_add_belt(actor_id: int, from: Dictionary, to: Dictionary) -> bool:
	var problem := ""
	if belts_in_pocket() <= 0:
		problem = "You have no vine belts left. The stall sells them."
	elif not from.get("kind", "") in ["chest", "pot", "kitchen"]:
		problem = "A belt has to start at a chest, the cooking pot or a village kitchen."
	elif same_end(from, to):
		problem = "A belt needs two different ends."
	elif belt_from(from) >= 0:
		problem = "There is already a belt starting here."
	elif to.get("kind", "") == "chute" and not has_upgrade("vine_chute"):
		problem = "There is no vine chute yet."
	elif belt_point(from).distance_to(belt_point(to)) > belt_max_length():
		problem = "Too far: a belt reaches %d metres. Use the vine chute to get down from the back." % int(belt_max_length())
	if problem != "":
		if actor_id == PLAYER_ID:
			toast.emit(problem)
			Sfx.play("error")
		return false
	belts.append({"from": {"kind": from["kind"], "index": int(from.get("index", 0))},
		"to": {"kind": to["kind"], "index": int(to.get("index", 0))},
		"items": [], "wait": 0.0, "blocked": false})
	if actor_id == PLAYER_ID:
		toast.emit("Belt laid from %s to %s." % [end_name(from), end_name(to)])
		Sfx.play("plant")
	changed.emit()
	return true


## Rolls a belt back up. Anything riding on it goes back where it came from.
func request_remove_belt(actor_id: int, belt_index: int) -> bool:
	if belt_index < 0 or belt_index >= belts.size():
		return false
	_remove_belt(belt_index)
	if actor_id == PLAYER_ID:
		toast.emit("Belt rolled up. You carry %d." % belts_in_pocket())
		Sfx.play("harvest")
	changed.emit()
	return true


func _remove_belt(belt_index: int) -> void:
	var belt: Dictionary = belts[belt_index]
	for entry in belt["items"]:
		if belt["from"]["kind"] == "chest":
			chests[belt["from"]["index"]]["items"].append(entry["item"])
		elif belt["from"]["kind"] == "kitchen":
			kitchen(Balance.KITCHEN_ORDER[belt["from"]["index"]])["ready"].append(entry["item"])
		elif Balance.is_dish(entry["item"]):
			pot_ready.append(entry["item"])
		else:
			pot_items.append(entry["item"])
	belts.remove_at(belt_index)


## Would the pot take this plant, counting what is already on its way there?
func _pot_accepts(item_id: String, on_the_way: Array) -> bool:
	if Balance.is_dish(item_id) or not pot_cooking.is_empty():
		return false
	if pot_items.size() + on_the_way.size() >= Balance.POT_CAPACITY:
		return false
	if cook_order() != "":
		# The cook only lets in what the ordered dish needs, in even shares, so
		# one plant cannot fill the pot and crowd out the others.
		var needs: Array = Balance.DISHES[cook_order()]["needs"]
		var share: int = Balance.POT_CAPACITY / needs.size()
		return needs.has(item_id) and pot_items.count(item_id) + on_the_way.count(item_id) < share
	var kinds := pot_kinds()
	for other in on_the_way:
		if not kinds.has(other):
			kinds.append(other)
	return kinds.has(item_id) or kinds.size() < Balance.POT_KINDS


## Everything riding towards the pot on any belt.
func _heading_for_pot() -> Array:
	var found: Array = []
	for belt in belts:
		if belt["to"]["kind"] == "pot":
			for entry in belt["items"]:
				found.append(entry["item"])
	return found


func _belt_accepts(belt: Dictionary, item_id: String, sending: bool) -> bool:
	var to: Dictionary = belt["to"]
	match to["kind"]:
		"pot":
			return _pot_accepts(item_id, _heading_for_pot() if sending else [])
		"chest":
			var riding: int = belt["items"].size() if sending else 0
			return chests[to["index"]]["items"].size() + riding < chest_capacity()
		"chute":
			return has_upgrade("vine_chute")
		"kitchen":
			var riding_there: Array = []
			if sending:
				for other in belts:
					if same_end(other["to"], to):
						for entry in other["items"]:
							riding_there.append(entry["item"])
			return kitchen_accepts(Balance.KITCHEN_ORDER[to["index"]], item_id, riding_there)
	return true


## Takes the next thing off the start of a belt that its far end will accept.
func _belt_take(belt: Dictionary) -> String:
	var source: Array = pot_ready
	if belt["from"]["kind"] == "chest":
		source = chests[belt["from"]["index"]]["items"]
	elif belt["from"]["kind"] == "kitchen":
		source = kitchen(Balance.KITCHEN_ORDER[belt["from"]["index"]])["ready"]
	for i in range(source.size() - 1, -1, -1):
		if _belt_accepts(belt, source[i], true):
			var item_id: String = source[i]
			source.remove_at(i)
			return item_id
	return ""


func _belt_deliver(belt_index: int, item_id: String) -> bool:
	var belt: Dictionary = belts[belt_index]
	if not _belt_accepts(belt, item_id, false):
		return false
	match belt["to"]["kind"]:
		"pot":
			pot_items.append(item_id)
		"chest":
			chests[belt["to"]["index"]]["items"].append(item_id)
		"chute":
			chute_items.append({"plant": item_id, "time_left": Balance.CHUTE_TIME})
		"kitchen":
			kitchen(Balance.KITCHEN_ORDER[belt["to"]["index"]])["items"].append(item_id)
		_:
			inventory(FIRST_BELT_ID + belt_index).append(item_id)
			request_feed(FIRST_BELT_ID + belt_index)
	return true


func _tick_belts(delta: float) -> void:
	for belt_index in belts.size():
		var belt: Dictionary = belts[belt_index]
		var items: Array = belt["items"]
		var stuck := false
		var moved := false
		# The item at the front arrives first. One that cannot be delivered waits
		# at the end and holds up the belt until there is room.
		for i in items.size():
			items[i]["time_left"] = maxf(0.0, items[i]["time_left"] - delta)
		while not items.is_empty() and items[0]["time_left"] <= 0.0:
			if _belt_deliver(belt_index, items[0]["item"]):
				items.remove_at(0)
				moved = true
			else:
				stuck = true
				break
		belt["blocked"] = stuck
		belt["wait"] = maxf(0.0, belt["wait"] - delta)
		if not stuck and belt["wait"] <= 0.0:
			var item_id := _belt_take(belt)
			if item_id != "":
				items.append({"item": item_id, "time_left": belt_time(belt)})
				belt["wait"] = Balance.BELT_INTERVAL
				moved = true
		if moved:
			changed.emit()


## Switches the vine chute between feeding the mouth and filling the cooking pot.
func request_toggle_chute_target(actor_id: int) -> bool:
	if not has_upgrade("vine_chute") or not has_upgrade("cooking_pot"):
		return false
	chute_to_pot = not chute_to_pot
	if actor_id == PLAYER_ID:
		toast.emit("The vine chute now ends at %s." % ("the cooking pot" if chute_to_pot else "the mouth"))
		Sfx.play("click")
	changed.emit()
	return true


# ------------------------------------------------------------- cooking pot --

## The different plants in the pot, in the order they went in.
func pot_kinds() -> Array:
	var kinds: Array = []
	for plant_id in pot_items:
		if not kinds.has(plant_id):
			kinds.append(plant_id)
	return kinds


## A name for a mix that does not depend on the order, like "glowcap+moss".
func mix_key(kinds: Array) -> String:
	var sorted := kinds.duplicate()
	sorted.sort()
	return "+".join(sorted)


## The dish these plants make together, or "" if they only make mush.
func recipe_for(kinds: Array) -> String:
	var key := mix_key(kinds)
	for dish_id in Balance.DISH_ORDER:
		if mix_key(Balance.DISHES[dish_id]["needs"]) == key:
			return dish_id
	return ""


## How many of the things this actor carries could go in the pot right now.
func pot_room_for(actor_id: int) -> int:
	if not pot_cooking.is_empty():
		return 0
	var kinds := pot_kinds()
	var room: int = Balance.POT_CAPACITY - pot_items.size()
	var fits := 0
	for item_id in inventory(actor_id):
		if fits >= room or Balance.is_dish(item_id):
			continue
		if not kinds.has(item_id):
			if kinds.size() >= Balance.POT_KINDS:
				continue
			kinds.append(item_id)
		fits += 1
	return fits


## Drops the actor's raw plants into the pot. Dishes stay in their hands, and so does
## anything that would be a fourth kind of plant. Returns how many went in.
func request_pot_add(actor_id: int) -> int:
	if not has_upgrade("cooking_pot") or not pot_cooking.is_empty():
		return 0
	var bag := inventory(actor_id)
	var kinds := pot_kinds()
	var kept: Array = []
	var added := 0
	for item_id in bag.duplicate():
		var fits: bool = not Balance.is_dish(item_id) and pot_items.size() < Balance.POT_CAPACITY \
			and (kinds.has(item_id) or kinds.size() < Balance.POT_KINDS)
		if fits:
			if not kinds.has(item_id):
				kinds.append(item_id)
			pot_items.append(item_id)
			added += 1
		else:
			kept.append(item_id)
	bag.clear()
	bag.append_array(kept)
	if added > 0:
		if actor_id == PLAYER_ID:
			Sfx.play("water")
		changed.emit()
	elif actor_id == PLAYER_ID and not kept.is_empty():
		toast.emit("The pot only takes %d different plants at a time." % Balance.POT_KINDS)
	return added


## How many portions a stir would make: one of each plant goes into each portion.
func pot_portions() -> int:
	var kinds := pot_kinds()
	if kinds.size() < 2:
		return 0
	var portions := 9999
	for plant_id in kinds:
		portions = mini(portions, pot_items.count(plant_id))
	return portions


## Stirs the pot. A mix that is a recipe starts cooking. A mix that is not stays in
## the pot unharmed, and the game remembers it was mush.
func request_pot_stir(actor_id: int) -> bool:
	if not has_upgrade("cooking_pot") or not pot_cooking.is_empty():
		return false
	var kinds := pot_kinds()
	if kinds.size() < 2:
		if actor_id == PLAYER_ID:
			toast.emit("A dish needs two or three different plants in the pot.")
		return false
	var dish_id := recipe_for(kinds)
	if dish_id == "":
		var key := mix_key(kinds)
		if not tried_mixes.has(key):
			tried_mixes.append(key)
		if actor_id == PLAYER_ID:
			var names: Array = []
			for plant_id in kinds:
				names.append(Balance.item_name(plant_id))
			toast.emit("%s just make mush. Nothing is lost: press Q to take them back out." % " and ".join(names))
			Sfx.play("error")
		changed.emit()
		return false
	var portions := pot_portions()
	for plant_id in kinds:
		for i in portions:
			pot_items.erase(plant_id)
	pot_cooking = {"dish": dish_id, "portions": portions,
		"time_left": Balance.POT_TIME + Balance.POT_TIME_PER_PORTION * (portions - 1)}
	if actor_id == PLAYER_ID:
		Sfx.play("water")
	changed.emit()
	return true


## Takes finished dishes out of the pot, as many as the actor can carry.
func request_pot_take(actor_id: int) -> int:
	var bag := inventory(actor_id)
	var taken := 0
	while not pot_ready.is_empty() and bag.size() < capacity(actor_id):
		bag.append(pot_ready.pop_back())
		taken += 1
	if taken > 0:
		if actor_id == PLAYER_ID:
			Sfx.play("harvest")
		changed.emit()
	return taken


## Takes raw plants back out of the pot (for a mix that did not work).
func request_pot_tip(actor_id: int) -> int:
	if not pot_cooking.is_empty():
		return 0
	var bag := inventory(actor_id)
	var taken := 0
	while not pot_items.is_empty() and bag.size() < capacity(actor_id):
		bag.append(pot_items.pop_back())
		taken += 1
	if taken > 0:
		if actor_id == PLAYER_ID:
			Sfx.play("harvest")
		changed.emit()
	elif actor_id == PLAYER_ID and not pot_items.is_empty():
		toast.emit("Your hands are full.")
	return taken


# ----------------------------------------------------------------- the cook --

## The dish the cook is working on, or "" if there is no cook or no order.
func cook_order() -> String:
	if has_upgrade("cook") and has_upgrade("cooking_pot") and known_dishes.has(cook_dish):
		return cook_dish
	return ""


## Tells the cook which dish to make. Pass "" (or the same dish again) to let it rest.
func request_set_cook_dish(actor_id: int, dish_id: String) -> bool:
	if not has_upgrade("cook"):
		return false
	if dish_id != "" and not known_dishes.has(dish_id):
		if actor_id == PLAYER_ID:
			toast.emit("The cook only makes dishes you have found yourself.")
		return false
	cook_dish = "" if dish_id == cook_dish else dish_id
	_cook_wait = Balance.COOK_THINK_TIME
	if actor_id == PLAYER_ID:
		if cook_dish == "":
			toast.emit("The cook puts its feet up.")
		else:
			toast.emit("The cook will make %s whenever the plants are in the pot." % Balance.item_name(cook_dish))
		Sfx.play("click")
	changed.emit()
	return true


## What the cook is doing, in a few words, for the sign over its head.
func cook_status() -> String:
	if not has_upgrade("cook"):
		return ""
	var dish_id := cook_order()
	if dish_id == "":
		return "Cook: no order yet (press B)"
	if not pot_cooking.is_empty():
		return "Cook: making %s" % Balance.item_name(dish_id)
	if pot_ready.size() >= Balance.COOK_SHELF:
		return "Cook: the pot is full of dishes"
	for plant_id in Balance.DISHES[dish_id]["needs"]:
		if not pot_items.has(plant_id):
			return "Cook: waiting for %s" % Balance.item_name(plant_id)
	return "Cook: getting ready..."


func _tick_cook(delta: float) -> void:
	var dish_id := cook_order()
	if dish_id == "" or not pot_cooking.is_empty() or pot_ready.size() >= Balance.COOK_SHELF:
		_cook_wait = Balance.COOK_THINK_TIME
		return
	var needs: Array = Balance.DISHES[dish_id]["needs"]
	var portions: int = Balance.COOK_BATCH
	for plant_id in needs:
		portions = mini(portions, pot_items.count(plant_id))
	if portions <= 0:
		_cook_wait = Balance.COOK_THINK_TIME
		return
	_cook_wait -= delta
	if _cook_wait > 0.0:
		return
	_cook_wait = Balance.COOK_THINK_TIME
	for plant_id in needs:
		for i in portions:
			pot_items.erase(plant_id)
	pot_cooking = {"dish": dish_id, "portions": portions, "by_cook": true,
		"time_left": (Balance.POT_TIME + Balance.POT_TIME_PER_PORTION * (portions - 1)) * Balance.COOK_SLOWNESS}
	changed.emit()


func dish_count(dish_id: String) -> int:
	return int(dish_counts.get(dish_id, 0))


## A hint for a dish that has not been found yet. It gives more away the more of
## its plants you can already grow.
func dish_hint(dish_id: String) -> String:
	var needs: Array = Balance.DISHES[dish_id]["needs"]
	var owned: Array = []
	for plant_id in needs:
		if is_seed_unlocked(plant_id):
			owned.append(plant_id)
	var size_word := "Two" if needs.size() == 2 else "Three"
	if owned.is_empty():
		return "%s plants, none of which you can grow yet." % size_word
	if owned.size() < needs.size():
		return "%s plants. One is %s. Another is a plant you cannot grow yet." % [
			size_word, Balance.item_name(owned[0])]
	# You can grow all of it: name one plant and describe the dream of the dish.
	return "%s plants you already grow. One is %s. The giant would call it \"%s\"." % [
		size_word, Balance.item_name(owned[0]), Balance.DISHES[dish_id]["word"]]


func _tick_pot(delta: float) -> void:
	if pot_cooking.is_empty():
		return
	pot_cooking["time_left"] -= delta
	if pot_cooking["time_left"] > 0.0:
		return
	var dish_id: String = pot_cooking["dish"]
	var portions: int = pot_cooking["portions"]
	var by_cook: bool = pot_cooking.get("by_cook", false)
	pot_cooking = {}
	for i in portions:
		pot_ready.append(dish_id)
	dish_counts[dish_id] = dish_count(dish_id) + portions
	var is_new := not known_dishes.has(dish_id)
	if is_new:
		known_dishes.append(dish_id)
		coins += Balance.RECIPE_REWARD
		toast.emit("New dish: %s! Worth %d growth each. The tinyfolk pay %d coins for the recipe." % [
			Balance.item_name(dish_id), int(Balance.DISHES[dish_id]["growth"]), Balance.RECIPE_REWARD])
		if known_dishes.size() == Balance.DISH_ORDER.size():
			toast.emit("The recipe book is full! Every dish found.")
	elif not by_cook:
		toast.emit("%d x %s is ready in the pot." % [portions, Balance.item_name(dish_id)])
	if not by_cook:
		Sfx.play("buy")
	dish_cooked.emit(dish_id, portions, is_new)
	changed.emit()


func _tick_chute(delta: float) -> void:
	if chute_items.is_empty():
		return
	var arrived := inventory(CHUTE_ID)
	for i in range(chute_items.size() - 1, -1, -1):
		chute_items[i]["time_left"] -= delta
		if chute_items[i]["time_left"] <= 0.0:
			arrived.append(chute_items[i]["plant"])
			chute_items.remove_at(i)
	if chute_to_pot and has_upgrade("cooking_pot"):
		# Plants the pot can take go in the pot. Anything else is eaten as usual.
		for i in range(arrived.size() - 1, -1, -1):
			if _pot_accepts(arrived[i], []):
				pot_items.append(arrived[i])
				arrived.remove_at(i)
				changed.emit()
	if not arrived.is_empty():
		request_feed(CHUTE_ID)


## The giant hiccups now and then. Every ripe plant is shaken loose for a while.
func _tick_hiccup(delta: float) -> void:
	if stats["fed"] == 0:
		return  # No surprises until the player knows the basics.
	_next_hiccup_in -= delta
	if _next_hiccup_in <= 0.0:
		do_hiccup()


## Makes the giant hiccup right now. Returns how many plants were shaken loose.
func do_hiccup() -> int:
	_next_hiccup_in = randf_range(Balance.HICCUP_GAP_MIN, Balance.HICCUP_GAP_MAX)
	var loosened := 0
	for i in unlocked_tiles():
		var tile: Dictionary = tiles[i]
		if tile["plant"] != "" and tile["progress"] >= 1.0:
			tile["loose"] = Balance.HICCUP_LOOSE_TIME
			loosened += 1
			tile_changed.emit(i)
	if loosened > 0:
		toast.emit("Hic! %d ripe %s shook loose. Pick %s in the next %d seconds for a bonus." % [
			loosened, "plant" if loosened == 1 else "plants",
			"it" if loosened == 1 else "them", int(Balance.HICCUP_LOOSE_TIME)])
	else:
		toast.emit("Hic! Nothing was ripe to shake loose. Ripe plants give a bonus after a hiccup.")
	hiccuped.emit(loosened)
	changed.emit()
	return loosened


func _tick_variety(delta: float) -> void:
	for plant_id in recent_foods.keys():
		recent_foods[plant_id] -= delta
		if recent_foods[plant_id] <= 0.0:
			recent_foods.erase(plant_id)


func _tile_ok(index: int) -> bool:
	return is_tile_unlocked(index)


# -------------------------------------------------------------- save and load --

func _new_game_data() -> void:
	coins = 0
	growth = 0.0
	stage = 0
	woken = false
	play_seconds = 0.0
	upgrades = {}
	inventories = {}
	craving = ""
	craving_time_left = 0.0
	craving_fed = 0
	craving_streak = 0
	contentment = Balance.MOOD_START
	recent_foods = {}
	beetle_jobs = []
	bird_crops = {}
	chute_items = []
	snail_regions = []
	kitchens = {}
	village_request = {}
	village_done = 0
	village_skip_wait = 0.0
	belts = []
	cook_dish = ""
	chute_to_pot = false
	pot_items = []
	pot_cooking = {}
	pot_ready = []
	known_dishes = []
	dish_counts = {}
	tried_mixes = []
	chests = []
	_rumble_ready = true
	_next_craving_in = 90.0
	_next_hiccup_in = randf_range(Balance.HICCUP_GAP_MIN, Balance.HICCUP_GAP_MAX)
	sneeze_wait = 0.0
	stats = {"planted": 0, "harvested": 0, "fed": 0, "sold": 0}
	# Things the Seed Bank gives every new garden.
	if bank_level("pocket_money") > 0:
		coins = int(Balance.BANK_UPGRADES["pocket_money"]["amounts"][bank_level("pocket_money") - 1])
	if bank_level("old_friend") > 0:
		upgrades["beetle"] = 1
	if bank_level("family_cookbook") > 0:
		known_dishes = bank_recipes.duplicate()
	tiles = []
	for i in TOTAL_TILES:
		tiles.append({"plant": "", "progress": 0.0, "water": 0.0, "fertility": 0.0, "loose": 0.0})


func save_game() -> void:
	var data := {
		"version": 1,
		"saved_at": Time.get_unix_time_from_system(),
		"coins": coins,
		"growth": growth,
		"stage": stage,
		"woken": woken,
		"valley": valley,
		"play_seconds": play_seconds,
		"upgrades": upgrades,
		"tiles": tiles,
		"stats": stats,
		"contentment": contentment,
		"recent_foods": recent_foods,
		"chests": chests,
		"beetle_jobs": beetle_jobs,
		"bird_crops": bird_crops,
		"chute_items": chute_items,
		"village_request": village_request,
		"village_done": village_done,
		"kitchens": kitchens,
		"snail_regions": snail_regions,
		"belts": belts,
		"chute_to_pot": chute_to_pot,
		"cook_dish": cook_dish,
		"pot_items": pot_items,
		"pot_cooking": pot_cooking,
		"pot_ready": pot_ready,
		"known_dishes": known_dishes,
		"dish_counts": dish_counts,
		"tried_mixes": tried_mixes,
		"craving_streak": craving_streak,
		"carried": inventory(PLAYER_ID),
	}
	var file := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if file:
		file.store_string(JSON.stringify(data))


func load_game() -> void:
	if not FileAccess.file_exists(SAVE_PATH):
		return
	var file := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if not file:
		return
	var data = JSON.parse_string(file.get_as_text())
	if typeof(data) != TYPE_DICTIONARY:
		return
	coins = int(data.get("coins", 0))
	growth = float(data.get("growth", 0.0))
	contentment = clampf(float(data.get("contentment", Balance.MOOD_START)), 0.0, 1.0)
	_rumble_ready = contentment >= Balance.MOOD_RUMBLE_BELOW
	for plant_id in data.get("recent_foods", {}):
		if Balance.is_item(plant_id):
			recent_foods[plant_id] = float(data["recent_foods"][plant_id])
	stage = clampi(int(data.get("stage", 0)), 0, Balance.STAGE_GOALS.size())
	woken = bool(data.get("woken", false)) and is_final_stage()
	valley = str(data.get("valley", "sunny"))
	if not Balance.VALLEYS.has(valley):
		valley = "sunny"
	play_seconds = float(data.get("play_seconds", 0.0))
	for id in data.get("upgrades", {}):
		if Balance.UPGRADES.has(id):
			upgrades[id] = int(data["upgrades"][id])
	for key in data.get("stats", {}):
		stats[key] = int(data["stats"][key])
	var saved_tiles: Array = data.get("tiles", [])
	for i in mini(saved_tiles.size(), TOTAL_TILES):
		var saved: Dictionary = saved_tiles[i]
		var plant := str(saved.get("plant", ""))
		if plant != "" and not Balance.PLANTS.has(plant):
			plant = ""
		tiles[i] = {
			"plant": plant,
			"progress": float(saved.get("progress", 0.0)),
			"water": float(saved.get("water", 0.0)),
			"fertility": float(saved.get("fertility", 0.0)),
			"loose": 0.0,
		}
	for entry in data.get("chute_items", []):
		if Balance.is_item(entry.get("plant", "")):
			chute_items.append({"plant": str(entry["plant"]), "time_left": float(entry.get("time_left", 1.0))})
	for region in data.get("bird_crops", {}):
		if Balance.REGIONS.has(region):
			bird_crops[region] = str(data["bird_crops"][region])
	for job in data.get("beetle_jobs", []):
		beetle_jobs.append(str(job) if Balance.BEETLE_JOBS.has(str(job)) else "pick")
	craving_streak = clampi(int(data.get("craving_streak", 0)), 0, Balance.CRAVING_STREAK_CAP)
	for saved_chest in data.get("chests", []):
		var kept: Array = []
		for plant_id in saved_chest.get("items", []):
			if Balance.is_item(plant_id):
				kept.append(str(plant_id))
		chests.append({"x": float(saved_chest.get("x", 0.0)), "y": float(saved_chest.get("y", 0.0)),
			"z": float(saved_chest.get("z", 0.0)), "items": kept})
	var bag := inventory(PLAYER_ID)
	for plant_id in data.get("carried", []):
		if Balance.is_item(plant_id):
			bag.append(str(plant_id))
	for plant_id in data.get("pot_items", []):
		if Balance.PLANTS.has(plant_id):
			pot_items.append(str(plant_id))
	for dish_id in data.get("pot_ready", []):
		if Balance.DISHES.has(dish_id):
			pot_ready.append(str(dish_id))
	for dish_id in data.get("known_dishes", []):
		if Balance.DISHES.has(dish_id) and not known_dishes.has(dish_id):
			known_dishes.append(str(dish_id))
	village_done = int(data.get("village_done", 0))
	for region in data.get("snail_regions", []):
		snail_regions.append(str(region))
	var saved_kitchens: Dictionary = data.get("kitchens", {})
	for id in saved_kitchens:
		if not Balance.KITCHENS.has(id):
			continue
		var k := kitchen(str(id))
		for item_id in saved_kitchens[id].get("items", []):
			if Balance.is_item(item_id):
				k["items"].append(str(item_id))
		for item_id in saved_kitchens[id].get("ready", []):
			if Balance.DISHES.has(item_id):
				k["ready"].append(str(item_id))
		k["order"] = str(saved_kitchens[id].get("order", ""))
		var busy: Dictionary = saved_kitchens[id].get("cooking", {})
		if Balance.DISHES.has(busy.get("dish", "")):
			k["cooking"] = {"dish": str(busy["dish"]), "portions": int(busy.get("portions", 1)),
				"time_left": float(busy.get("time_left", 1.0))}
	var wanted: Dictionary = data.get("village_request", {})
	if Balance.is_item(wanted.get("item", "")):
		village_request = {"who": str(wanted.get("who", "A villager")), "item": str(wanted["item"]),
			"need": int(wanted.get("need", 3)), "given": int(wanted.get("given", 0))}
	chute_to_pot = bool(data.get("chute_to_pot", false))
	cook_dish = str(data.get("cook_dish", ""))
	if not Balance.DISHES.has(cook_dish):
		cook_dish = ""
	for saved_belt in data.get("belts", []):
		var from: Dictionary = saved_belt.get("from", {})
		var to: Dictionary = saved_belt.get("to", {})
		var ok: bool = from.get("kind", "") in ["chest", "pot", "kitchen"] and to.get("kind", "") in ["chest", "pot", "mouth", "chute", "kitchen"]
		for end in [from, to]:
			if end.get("kind", "") == "chest" and (int(end.get("index", -1)) < 0 or int(end.get("index", -1)) >= chests.size()):
				ok = false
		if not ok or belts.size() >= upgrade_count("vine_belt"):
			continue
		var riding: Array = []
		for entry in saved_belt.get("items", []):
			if Balance.is_item(entry.get("item", "")):
				riding.append({"item": str(entry["item"]), "time_left": float(entry.get("time_left", 0.0))})
		belts.append({"from": {"kind": str(from["kind"]), "index": int(from.get("index", 0))},
			"to": {"kind": str(to["kind"]), "index": int(to.get("index", 0))},
			"items": riding, "wait": 0.0, "blocked": false})
	for dish_id in data.get("dish_counts", {}):
		if Balance.DISHES.has(dish_id):
			dish_counts[dish_id] = int(data["dish_counts"][dish_id])
	for key in data.get("tried_mixes", []):
		if not tried_mixes.has(str(key)):
			tried_mixes.append(str(key))
	var cooking: Dictionary = data.get("pot_cooking", {})
	if Balance.DISHES.has(cooking.get("dish", "")):
		pot_cooking = {"dish": str(cooking["dish"]), "portions": int(cooking.get("portions", 1)),
			"by_cook": bool(cooking.get("by_cook", false)),
			"time_left": float(cooking.get("time_left", 1.0))}
	if data.has("saved_at"):
		apply_away_time(Time.get_unix_time_from_system() - float(data["saved_at"]))


## Catches the game up on time spent closed: plants grow, and Picker beetles keep
## feeding the giant at a share of their usual pace. The giant never grows a whole
## stage while you are away. It waits so you can watch.
func apply_away_time(seconds: float) -> void:
	away_report = ""
	if seconds < Balance.AWAY_MIN_SECONDS:
		return
	var counted := minf(seconds, Balance.AWAY_MAX_SECONDS)

	# 1. Plants that were growing carry on.
	var ripened := 0
	for i in unlocked_tiles():
		var tile: Dictionary = tiles[i]
		if tile["plant"] == "" or tile["progress"] >= 1.0:
			continue
		tile["progress"] = minf(1.0, tile["progress"] + counted / _away_grow_time(i, tile["plant"]))
		if tile["progress"] >= 1.0:
			ripened += 1

	# 2. Picker beetles keep picking, replanting and delivering from the back.
	var pickers := 0
	for index in upgrade_count("beetle"):
		if beetle_job(index) == "pick":
			pickers += 1
	var fed_growth := 0.0
	var fed_items := 0.0
	if pickers > 0:
		var made_per_second := 0.0     # items the back garden makes
		var growth_per_second := 0.0   # what those items are worth
		var per_pick := 2.0 if has_upgrade("trowel") else 1.0
		for i in unlocked_tile_count():
			var plant_id: String = tiles[i]["plant"]
			if plant_id == "":
				continue
			# A bush only has to regrow its fruit, not the whole plant.
			var regrow_share: float = 1.0 - float(Balance.PLANTS[plant_id].get("regrow", 0.0))
			var rate: float = per_pick / (_away_grow_time(i, plant_id) * regrow_share)
			made_per_second += rate
			growth_per_second += rate * float(Balance.PLANTS[plant_id]["growth"])
		var trip := Balance.AWAY_TRIP_CHUTE if has_upgrade("vine_chute") else Balance.AWAY_TRIP_WALK
		var carried_per_second := pickers * capacity(FIRST_BEETLE_ID) / trip
		if made_per_second > 0.0:
			var share := minf(1.0, carried_per_second / made_per_second) * Balance.AWAY_HELPER_SHARE
			fed_items = made_per_second * share * counted
			fed_growth = growth_per_second * share * counted

	var waiting := false
	if fed_growth > 0.0:
		if not woken:
			var room := maxf(0.0, stage_goal() - 1.0 - growth)
			if fed_growth > room:
				fed_growth = room
				waiting = true
		growth += fed_growth
		stats["fed"] += int(fed_items)

	var minutes := int(counted / 60.0)
	var lines: Array = ["Welcome back! You were away for %s." % (
		"%d minutes" % minutes if minutes < 120 else "2 hours or more")]
	if ripened > 0:
		lines.append("%d %s finished growing." % [ripened, "plant" if ripened == 1 else "plants"])
	if fed_growth >= 1.0:
		lines.append("Your beetles fed the giant %d growth." % int(fed_growth))
	if waiting:
		lines.append("It is nearly ready to grow, and waited so you could watch.")
	if lines.size() > 1:
		away_report = "\n".join(lines)


## Seconds a plant takes to grow on this patch with nobody about (mood is ignored).
func _away_grow_time(tile_index: int, plant_id: String) -> float:
	var time: float = float(Balance.PLANTS[plant_id]["grow_time"])
	if has_upgrade("sprinkler") or is_always_wet(tile_index):
		time /= Balance.WATER_SPEED
	if Balance.PLANTS[plant_id].get("thirsty", false) and not has_upgrade("sprinkler") \
			and not is_always_wet(tile_index) and not _has_waterer():
		return INF   # nobody to water it, so it waits
	return time / (place_speed(tile_index, plant_id) * neighbour_speed(tile_index))


func _has_waterer() -> bool:
	for index in upgrade_count("beetle"):
		if beetle_job(index) == "water":
			return true
	return false


## Wipes the save and starts again from bare rock.
# ---------------------------------------------------------------- seed bank --

func bank_level(id: String) -> int:
	return int(bank_upgrades.get(id, 0))


## What a Seed Bank upgrade gives at its current level (0 if not bought).
func bank_amount(id: String) -> float:
	return bank_level(id) * float(Balance.BANK_UPGRADES[id].get("amount", 0.0))


func bank_max_level(id: String) -> int:
	return Balance.BANK_UPGRADES[id]["costs"].size()


## The price of the next level, or 0 if there is none.
func bank_cost(id: String) -> int:
	if bank_level(id) >= bank_max_level(id):
		return 0
	return int(Balance.BANK_UPGRADES[id]["costs"][bank_level(id)])


## Golden seeds this garden would pay if the giant woke now.
func wake_reward() -> int:
	return Balance.BANK_SEEDS_PER_WAKE + known_dishes.size() + village_done / Balance.BANK_REQUESTS_PER_SEED


func request_bank_buy(_actor_id: int, id: String) -> bool:
	if not Balance.BANK_UPGRADES.has(id):
		return false
	var cost := bank_cost(id)
	if cost == 0 or bank_seeds < cost:
		Sfx.play("error")
		return false
	bank_seeds -= cost
	bank_upgrades[id] = bank_level(id) + 1
	Sfx.play("buy")
	save_bank()
	changed.emit()
	return true


func save_bank() -> void:
	for dish_id in known_dishes:
		if not bank_recipes.has(dish_id):
			bank_recipes.append(dish_id)
	var file := FileAccess.open(BANK_PATH, FileAccess.WRITE)
	if file:
		file.store_string(JSON.stringify({"seeds": bank_seeds, "upgrades": bank_upgrades,
			"recipes": bank_recipes, "wakes": wakes}))


func load_bank() -> void:
	if not FileAccess.file_exists(BANK_PATH):
		return
	var file := FileAccess.open(BANK_PATH, FileAccess.READ)
	if not file:
		return
	var data = JSON.parse_string(file.get_as_text())
	if typeof(data) != TYPE_DICTIONARY:
		return
	bank_seeds = maxi(0, int(data.get("seeds", 0)))
	wakes = maxi(0, int(data.get("wakes", 0)))
	for id in data.get("upgrades", {}):
		if Balance.BANK_UPGRADES.has(id):
			bank_upgrades[id] = clampi(int(data["upgrades"][id]), 0, bank_max_level(id))
	for dish_id in data.get("recipes", []):
		if Balance.is_dish(str(dish_id)) and not bank_recipes.has(str(dish_id)):
			bank_recipes.append(str(dish_id))


## How long this garden has been played, in words.
func play_time_text() -> String:
	var minutes := int(play_seconds / 60.0)
	if minutes < 60:
		return "%d minutes" % minutes
	return "%d hours %d minutes" % [minutes / 60, minutes % 60]


## Wipes the garden. Give a valley id to start the new one somewhere else.
func reset_game(new_valley: String = "") -> void:
	save_bank()      # remembers this garden's recipes before it is wiped
	if Balance.VALLEYS.has(new_valley) and (new_valley == "sunny" or wakes > 0):
		valley = new_valley
	_new_game_data()
	if FileAccess.file_exists(SAVE_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE_PATH))
	game_reset.emit()
	changed.emit()


# ------------------------------------------------------------------ controls --

func _setup_controls() -> void:
	_add_keys("move_forward", [KEY_W, KEY_UP])
	_add_keys("move_back", [KEY_S, KEY_DOWN])
	_add_keys("move_left", [KEY_A, KEY_LEFT])
	_add_keys("move_right", [KEY_D, KEY_RIGHT])
	_add_keys("jump", [KEY_SPACE])
	_add_keys("sprint", [KEY_SHIFT])
	_add_keys("interact", [KEY_E, KEY_F, KEY_ENTER])
	# Left mouse button also works for "do the thing".
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	InputMap.action_add_event("interact", click)
	_add_keys("seed_1", [KEY_1])
	_add_keys("seed_2", [KEY_2])
	_add_keys("seed_3", [KEY_3])
	_add_keys("seed_4", [KEY_4])
	_add_keys("seed_5", [KEY_5])
	_add_keys("seed_6", [KEY_6])
	_add_keys("seed_7", [KEY_7])
	_add_keys("seed_8", [KEY_8])
	_add_keys("seed_9", [KEY_9])
	_add_keys("seed_10", [KEY_0])
	_add_keys("seed_11", [KEY_MINUS])
	_add_keys("seed_12", [KEY_EQUAL])
	_add_keys("seed_prev", [KEY_Z])
	_add_keys("seed_next", [KEY_X])
	_add_keys("place", [KEY_Q])
	_add_keys("beetle_job", [KEY_R])
	_add_keys("book", [KEY_B, KEY_TAB])
	_add_keys("belt", [KEY_V])
	_add_keys("menu", [KEY_ESCAPE])


func _add_keys(action: String, keys: Array) -> void:
	if not InputMap.has_action(action):
		InputMap.add_action(action)
	for key in keys:
		var event := InputEventKey.new()
		event.physical_keycode = key
		InputMap.action_add_event(action, event)
