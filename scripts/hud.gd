extends CanvasLayer
## Everything drawn flat on the screen: the growth bar, coins, hints, the E prompt,
## the shop window, the pause menu and the start screen.

const CREAM := Color(0.98, 0.95, 0.86)
const BROWN := Color(0.3, 0.22, 0.16)
const GREEN := Color(0.42, 0.65, 0.3)
const GOLD := Color(0.96, 0.75, 0.25)

var player: CharacterBody3D

var _root: Control
var _stage_label: Label
var _growth_bar: ProgressBar
var _growth_label: Label
var _coins_label: Label
var _carry_label: Label
var _seed_grid: GridContainer
var _craving_label: Label
var _mood_bar: ProgressBar
var _mood_fill: StyleBoxFlat
var _mood_label: Label
var _variety_label: Label
var _hint_label: Label
var _prompt_panel: PanelContainer
var _prompt_label: Label
var _seed_labels: Array = []
var _chest_hint: Label
var _toast_box: VBoxContainer
var _shop: PanelContainer
var _book: PanelContainer
var _book_list: VBoxContainer
var _book_title: Label
var _shop_sell_button: Button
var _shop_coins: Label
var _shop_list: VBoxContainer
var _menu: PanelContainer
var _start: PanelContainer
var _bank: PanelContainer
var _bank_list: VBoxContainer
var _bank_seeds: Label
var _bank_from: Control          # the screen to go back to when the bank closes
var _ending: PanelContainer
var _ending_text: Label
var _fade: ColorRect
var _banner: Label
var _status_box: Control
var _shown_growth := 0.0
var _in_cutscene := false


func _ready() -> void:
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_root)
	_build_status()
	_build_hint_and_prompt()
	_build_seed_bar()
	_build_toasts()
	_build_banner()
	_build_shop()
	_build_book()
	_build_menu()
	_build_ending()
	_build_start_screen()
	_build_bank()
	Game.toast.connect(show_toast)
	Game.changed.connect(_refresh_shop)
	Game.changed.connect(_refresh_book)
	_shown_growth = Game.growth
	_refresh_shop()


func _process(delta: float) -> void:
	# Status panel
	_stage_label.text = "The giant: %s" % ("Awake, and napping again" if Game.woken else Balance.STAGE_NAMES[Game.stage])
	if Game.woken:
		_growth_bar.max_value = 1.0
		_growth_bar.value = 1.0
		_growth_label.text = "It woke up! Extra growth since: %d" % int(Game.growth - Balance.WAKE_GOAL)
	else:
		_shown_growth = lerpf(_shown_growth, Game.growth, minf(1.0, delta * 4.0))
		_growth_bar.max_value = Game.stage_goal()
		_growth_bar.value = _shown_growth
		_growth_label.text = "Growth %d / %d" % [int(Game.growth), int(Game.stage_goal())]
	_coins_label.text = "Coins: %d" % Game.coins
	var carried := Game.inventory(Game.PLAYER_ID).size()
	_carry_label.text = "Carrying: %d / %d" % [carried, Game.capacity(Game.PLAYER_ID)]
	_carry_label.modulate = GOLD if Game.is_full(Game.PLAYER_ID) else Color.WHITE
	_mood_bar.value = lerpf(_mood_bar.value, Game.contentment, minf(1.0, delta * 4.0))
	_mood_fill.bg_color = Color(0.75, 0.45, 0.4).lerp(Color(0.98, 0.62, 0.68), Game.contentment)
	_mood_label.text = "Mood: %s (plants grow x%.2f)" % [Game.mood_name(), Game.mood_speed()]
	# Variety only matters once there is more than one crop to grow.
	var seeds_owned := 1 if Game.has_upgrade("cooking_pot") else 0
	for plant_id in Balance.PLANT_ORDER:
		if Game.is_seed_unlocked(plant_id):
			seeds_owned += 1
	_variety_label.visible = seeds_owned > 1
	if _variety_label.visible:
		var names: Array = []
		var soonest := INF
		for plant_id in Balance.item_order():
			if Game.recent_foods.has(plant_id):
				names.append(Balance.item_name(plant_id))
				soonest = minf(soonest, Game.recent_foods[plant_id])
		if Game.variety_bonus() > 1.0:
			_variety_label.text = "Varied diet: +%d%% growth (%s, %ds)" % [
				int(round((Game.variety_bonus() - 1.0) * 100.0)), " + ".join(names), int(soonest)]
			_variety_label.modulate = GOLD
		else:
			_variety_label.text = "Varied diet: feed it 2 different foods for a bonus"
			_variety_label.modulate = Color(1.0, 1.0, 1.0, 0.7)
	if Game.craving != "":
		_craving_label.visible = true
		var progress := "met!" if Game.is_craving_met() else "%d / %d fed" % [
			Game.craving_fed, Game.craving_need()]
		_craving_label.text = "Dreaming of %s: x%.2f growth, %s (%ds)" % [
			Game.craving_name(), Game.craving_bonus(), progress,
			int(Game.craving_time_left)]
	elif Game.craving_streak > 0:
		_craving_label.visible = true
		_craving_label.text = "Craving streak: %d (next craving pays x%.2f)" % [
			Game.craving_streak, Game.craving_bonus()]
	else:
		_craving_label.visible = false

	_hint_label.text = _current_hint()

	# The E prompt
	var text: String = player.prompt_text
	_prompt_panel.visible = text != "" and not _shop.visible and not _book.visible and not _menu.visible and not _title_up()
	if player.prompt_usable:
		_prompt_label.text = "[E]  %s" % text
	else:
		_prompt_label.text = text

	# Seed bar
	for i in _seed_labels.size():
		var plant_id: String = Balance.PLANT_ORDER[i]
		var label: Label = _seed_labels[i]
		label.visible = true
		if not Game.is_seed_unlocked(plant_id):
			# Seeds 5 and up stay off the bar until you own them, to keep it short.
			label.visible = i < 4
			label.text = "%s  ???" % _seed_key(i)
			label.modulate = Color(1.0, 1.0, 1.0, 0.4)
		else:
			label.text = "%s  %s" % [_seed_key(i), Balance.PLANTS[plant_id]["name"]]
			label.modulate = GOLD if player.selected_seed == plant_id else Color.WHITE
	var shown := 0
	for label in _seed_labels:
		if label.visible:
			shown += 1
	_seed_grid.columns = shown if shown <= 7 else int(ceil(shown / 2.0))
	for label in _seed_labels:
		label.add_theme_font_size_override("font_size", 18 if shown <= 12 else 15)

	_chest_hint.visible = Game.chests_in_pocket() > 0
	_chest_hint.text = "Q  Place chest (%d)" % Game.chests_in_pocket()

	# Walk away from the stall and the shop closes itself.
	if _shop.visible and player.global_position.distance_to(player.main.stall_position()) > 8.0:
		close_shop()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("menu"):
		if _title_up() or _in_cutscene:
			return
		if _shop.visible:
			close_shop()
		elif _book.visible:
			close_book()
		elif _menu.visible:
			_close_menu()
		else:
			_menu.visible = true
			player.frozen = true
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	elif event.is_action_pressed("book"):
		if _book.visible:
			close_book()
		elif not (_title_up() or _in_cutscene or _shop.visible or _menu.visible):
			if Game.has_upgrade("cooking_pot"):
				open_book()
			else:
				show_toast("The recipe book comes with the Cooking Pot, from the stall.")
	elif event is InputEventMouseButton and event.pressed and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		# Clicked back on the game: grab the mouse again for camera control.
		if not _shop.visible and not _book.visible and not _menu.visible and not _title_up():
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


## The key shown beside a seed. Seeds past the twelfth are reached with Z and X.
func _seed_key(index: int) -> String:
	return Balance.SEED_KEYS[index] if index < Balance.SEED_KEYS.size() else "*"


## A little guide that always tells a new player what to try next.
func _current_hint() -> String:
	var stats: Dictionary = Game.stats
	var carried := Game.inventory(Game.PLAYER_ID).size()
	if stats["planted"] == 0:
		return "Walk forward onto a brown soil patch (marked E) and press E, or click, to plant moss."
	if stats["harvested"] == 0:
		return "When the moss puffs up and wobbles, press E to pick it."
	if stats["fed"] == 0:
		if carried > 0:
			return "Carry it to the giant's mouth: walk past the sign and down an arm. Shift to run."
		return "Pick some ripe moss with E."
	if stats["sold"] == 0 and not Game.has_upgrade("watering_can"):
		return "It ate it! The stall in front of the mouth buys food. Sell some moss to buy a watering can."
	if Game.woken:
		return "The giant has been for its walk and come back for a nap. The garden is yours to enjoy."
	if Game.is_final_stage():
		return "This is the last, longest bar. Fill it and the giant wakes up. Feasts and cravings are the fast way."
	if Game.stage == 0:
		return "Feed the giant to fill the growth bar. Food is growth OR coins, your choice."
	if Game.has_upgrade("beard_comb") and Game.tiles[Balance.BEARD_START]["fertility"] == 0.0 \
			and Game.tiles[Balance.BEARD_START + 1]["fertility"] == 0.0:
		return "The Beard Forest is open: on the ground beside the mouth. Press 4 for Beardberries."
	if Game.stage == 1 and not Game.has_upgrade("glowcap_spores"):
		return "It grew! New soil opened up, and the stall has new things to sell."
	return "Keep feeding. Every stage makes the giant bigger and opens more of its back."


# ------------------------------------------------------------------- toasts --

func show_toast(text: String) -> void:
	var label := _make_label(text, 20, CREAM)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_toast_box.add_child(label)
	var tween := label.create_tween()
	tween.tween_interval(2.6)
	tween.tween_property(label, "modulate:a", 0.0, 0.5)
	tween.tween_callback(label.queue_free)


func set_cutscene(active: bool) -> void:
	_in_cutscene = active
	_status_box.visible = not active
	_hint_label.visible = not active
	if active:
		close_shop()
		close_book()


## The big words on screen when the giant grows.
func show_stage_banner() -> void:
	var extra := "More of its back is open for planting. The stall has new stock."
	if Game.is_final_stage():
		extra = "It rolled over! The Belly Wetland is uncovered,\non the ground beside its right side. One more big bar and it wakes up."
	elif Game.stage == 3:
		extra = "The first stir! The Heart Plains are open."
	show_banner("The giant grew!  It is now: %s\n%s" % [Balance.STAGE_NAMES[Game.stage], extra], 4.2)


## Big words across the top of the screen for a few seconds.
func show_banner(text: String, seconds: float) -> void:
	_banner.text = text
	_banner.modulate.a = 0.0
	_banner.visible = true
	var tween := _banner.create_tween()
	tween.tween_property(_banner, "modulate:a", 1.0, 0.5)
	tween.tween_interval(seconds)
	tween.tween_property(_banner, "modulate:a", 0.0, 0.8)
	tween.tween_callback(func(): _banner.visible = false)


# --------------------------------------------------------------------- shop --

func open_shop() -> void:
	_shop.visible = true
	player.frozen = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_refresh_shop()


func close_shop() -> void:
	if not _shop.visible:
		return
	_shop.visible = false
	player.frozen = _in_cutscene
	if not _menu.visible and not _title_up():
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


# -------------------------------------------------------------- recipe book --

func open_book() -> void:
	_book.visible = true
	player.frozen = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_refresh_book()


func close_book() -> void:
	if not _book.visible:
		return
	_book.visible = false
	player.frozen = _in_cutscene
	if not _menu.visible and not _title_up():
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _refresh_book() -> void:
	if _book == null or not _book.visible:
		return
	_book_title.text = "Recipe book: %d of %d dishes found" % [Game.known_dishes.size(), Balance.DISH_ORDER.size()]
	for child in _book_list.get_children():
		child.queue_free()
	for dish_id in Balance.DISH_ORDER:
		var info: Dictionary = Balance.DISHES[dish_id]
		var row := VBoxContainer.new()
		row.add_theme_constant_override("separation", 0)
		if Game.known_dishes.has(dish_id):
			var names: Array = []
			for plant_id in info["needs"]:
				names.append(Balance.item_name(plant_id))
			row.add_child(_make_label("%s   (cooked %d)" % [info["name"], Game.dish_count(dish_id)], 20, BROWN))
			row.add_child(_make_label("%s.  Worth %d growth or %d coins." % [
				" + ".join(names), int(info["growth"]), int(info["sell"])], 16, BROWN.lightened(0.25)))
			if Game.has_upgrade("cook"):
				var order := Button.new()
				var making: bool = Game.cook_dish == dish_id
				order.text = "The cook is making this (click to stop)" if making else "Tell the cook to make this"
				order.add_theme_font_size_override("font_size", 15)
				order.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
				order.pressed.connect(func(): Game.request_set_cook_dish(Game.PLAYER_ID, dish_id))
				row.add_child(order)
		else:
			row.add_child(_make_label("? ? ?", 20, BROWN.lightened(0.35)))
			row.add_child(_make_label(Game.dish_hint(dish_id), 16, BROWN.lightened(0.35)))
		_book_list.add_child(row)
	if not Game.tried_mixes.is_empty():
		var lines: Array = []
		for key in Game.tried_mixes:
			var names: Array = []
			for plant_id in str(key).split("+"):
				if Balance.PLANTS.has(plant_id):
					names.append(Balance.item_name(plant_id))
			lines.append(" + ".join(names))
		var mush := _make_label("Just mush: " + ",  ".join(lines), 15, BROWN.lightened(0.3))
		mush.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_book_list.add_child(mush)


func _build_book() -> void:
	_book = _make_panel(CREAM, 22)
	_book.custom_minimum_size = Vector2(620.0, 0.0)
	_book.visible = false
	_centered(_book)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	_book.add_child(box)
	_book_title = _make_label("Recipe book", 28, BROWN)
	box.add_child(_book_title)
	box.add_child(_make_label("Try new mixes in the cooking pot to fill these pages. The tinyfolk pay %d coins for every new recipe." % Balance.RECIPE_REWARD, 15, BROWN.lightened(0.25)))
	box.add_child(HSeparator.new())
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(0.0, 380.0)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	box.add_child(scroll)
	_book_list = VBoxContainer.new()
	_book_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_book_list.add_theme_constant_override("separation", 12)
	scroll.add_child(_book_list)
	var close := Button.new()
	close.text = "Back to the garden  (B or Esc)"
	close.custom_minimum_size = Vector2(0.0, 40.0)
	close.pressed.connect(close_book)
	box.add_child(close)


func _refresh_shop() -> void:
	if _shop == null or not _shop.visible:
		return
	var carried := Game.inventory(Game.PLAYER_ID)
	_shop_coins.text = "You have %d coins" % Game.coins
	_shop_sell_button.disabled = carried.is_empty()
	if carried.is_empty():
		_shop_sell_button.text = "Nothing to sell (bring food from the garden)"
	else:
		_shop_sell_button.text = "Sell the %d things you are carrying for %d coins" % [
			carried.size(), Game.sell_value(carried)]
	for child in _shop_list.get_children():
		child.queue_free()
	var teased := false
	for id in Balance.UPGRADE_ORDER:
		var info: Dictionary = Balance.UPGRADES[id]
		if Game.stage < int(info["min_stage"]):
			if not teased:
				teased = true
				var teaser := _make_label("More stock arrives when the giant grows...", 16, BROWN.lightened(0.3))
				_shop_list.add_child(teaser)
			continue
		var favour := int(info.get("favour", 0))
		if Game.village_done < favour:
			var wait := _make_label("The villagers will bring something new once you have filled %d more of their requests." % (
				favour - Game.village_done), 15, BROWN.lightened(0.3))
			wait.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			_shop_list.add_child(wait)
			break   # one teaser is enough
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 12)
		var text_box := VBoxContainer.new()
		text_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var title: String = info["name"]
		if info.get("repeat", false) and Game.upgrade_count(id) > 0:
			title += "  (you have %d)" % Game.upgrade_count(id)
		text_box.add_child(_make_label(title, 19, BROWN))
		var desc := _make_label(info["desc"], 14, BROWN.lightened(0.25))
		desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		desc.custom_minimum_size.x = 380.0
		text_box.add_child(desc)
		row.add_child(text_box)
		var button := Button.new()
		button.custom_minimum_size = Vector2(130.0, 44.0)
		button.add_theme_font_size_override("font_size", 17)
		if not Game.can_buy_more(id):
			button.text = "Owned"
			button.disabled = true
		else:
			var cost := Game.upgrade_cost(id)
			button.text = "%d coins" % cost
			button.disabled = Game.coins < cost
			button.pressed.connect(func(): Game.request_buy(Game.PLAYER_ID, id))
		row.add_child(button)
		_shop_list.add_child(row)


# -------------------------------------------------------------------- menus --

func _close_menu() -> void:
	_menu.visible = false
	player.frozen = _in_cutscene
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


## Fades the whole screen to white (1) or back to clear (0). Wait for it with await.
func fade(alpha: float, seconds: float) -> void:
	_fade.visible = true
	var tween := _fade.create_tween()
	tween.tween_property(_fade, "color:a", alpha, seconds)
	await tween.finished
	_fade.visible = alpha > 0.0


## The ending screen, shown after the giant has walked away.
func show_ending() -> void:
	var stats: Dictionary = Game.stats
	_ending_text.text = ("It stretched, said good morning, and went for a walk with your garden on its back.\n\n"
		+ "Time in the garden: %s\n" % Game.play_time_text()
		+ "Plants picked: %d\n" % int(stats["harvested"])
		+ "Mouthfuls fed: %d\n" % int(stats["fed"])
		+ "Recipes found: %d of %d\n" % [Game.known_dishes.size(), Balance.DISH_ORDER.size() + Balance.FEAST_ORDER.size()]
		+ "Requests done for the tinyfolk: %d\n\n" % Game.village_done
		+ "You earned %d golden seeds for the Seed Bank." % Game.last_wake_seeds)
	_ending.visible = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _build_ending() -> void:
	_fade = ColorRect.new()
	_fade.color = Color(1.0, 1.0, 1.0, 0.0)
	_fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fade.visible = false
	_root.add_child(_fade)
	_ending = _make_panel(Color(0.98, 0.95, 0.86, 0.96), 30)
	_centered(_ending)
	_ending.visible = false
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 12)
	_ending.add_child(box)
	var title := _make_label("The giant woke up!", 44, GREEN.darkened(0.25))
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(title)
	_ending_text = _make_label("", 19, BROWN)
	_ending_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(_ending_text)
	box.add_child(HSeparator.new())
	box.add_child(_bank_button(_ending))
	var stay := Button.new()
	stay.name = "Stay"
	stay.text = "Keep this garden (the giant comes back for a nap)"
	stay.custom_minimum_size = Vector2(0.0, 48.0)
	stay.pressed.connect(func():
		Game.skip_title = true
		Game.save_game()
		get_tree().reload_current_scene())
	box.add_child(stay)
	box.add_child(_make_label("Or start a new garden. The Seed Bank is kept, the rest is erased.", 16, BROWN.lightened(0.2)))
	for valley_id in Balance.VALLEY_ORDER:
		box.add_child(_valley_button(valley_id))


# ---------------------------------------------------------------- seed bank --

## A button that wipes the garden and starts a new one in the given valley.
func _valley_button(valley_id: String) -> Button:
	var info: Dictionary = Balance.VALLEYS[valley_id]
	var button := Button.new()
	button.name = "Valley " + valley_id
	button.text = "New garden in %s\n%s" % [info["the_name"], info["desc"]]
	button.add_theme_font_size_override("font_size", 15)
	button.custom_minimum_size = Vector2(0.0, 48.0)
	button.pressed.connect(func(): Game.reset_game(valley_id))
	return button


## True while the title screen, the ending or the Seed Bank is in front.
func _title_up() -> bool:
	return _start.visible or _bank.visible or _ending.visible


## A button that opens the Seed Bank and comes back to `from` afterwards.
func _bank_button(from: Control) -> Button:
	var button := Button.new()
	button.name = "OpenBank"
	button.text = "Open the Seed Bank"
	button.custom_minimum_size = Vector2(0.0, 48.0)
	button.pressed.connect(func():
		_bank_from = from
		from.visible = false
		_bank.visible = true
		_refresh_bank()
		Sfx.play("click"))
	return button


func _close_bank() -> void:
	_bank.visible = false
	if _bank_from:
		_bank_from.visible = true
	Sfx.play("click")


func _refresh_bank() -> void:
	_bank_seeds.text = "Golden seeds: %d" % Game.bank_seeds
	for child in _bank_list.get_children():
		child.queue_free()
	for id in Balance.BANK_ORDER:
		var info: Dictionary = Balance.BANK_UPGRADES[id]
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 12)
		var text_box := VBoxContainer.new()
		text_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var title: String = info["name"]
		if Game.bank_max_level(id) > 1:
			title += "  (level %d of %d)" % [Game.bank_level(id), Game.bank_max_level(id)]
		text_box.add_child(_make_label(title, 19, BROWN))
		var desc := _make_label(info["desc"], 14, BROWN.lightened(0.25))
		desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		desc.custom_minimum_size.x = 380.0
		text_box.add_child(desc)
		row.add_child(text_box)
		var button := Button.new()
		button.name = "Buy " + id
		button.custom_minimum_size = Vector2(150.0, 44.0)
		button.add_theme_font_size_override("font_size", 17)
		var cost := Game.bank_cost(id)
		if cost == 0:
			button.text = "Owned"
			button.disabled = true
		else:
			button.text = "%d golden seeds" % cost
			button.disabled = Game.bank_seeds < cost
			button.pressed.connect(func():
				Game.request_bank_buy(Game.PLAYER_ID, id)
				_refresh_bank())
		row.add_child(button)
		_bank_list.add_child(row)


func _build_bank() -> void:
	_bank = _make_panel(CREAM, 22)
	_bank.custom_minimum_size = Vector2(640.0, 0.0)
	_bank.visible = false
	_centered(_bank)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	_bank.add_child(box)
	var top := HBoxContainer.new()
	box.add_child(top)
	var title := _make_label("The Seed Bank", 28, BROWN)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(title)
	_bank_seeds = _make_label("", 20, Color(0.7, 0.5, 0.1))
	top.add_child(_bank_seeds)
	var about := _make_label("Waking a giant pays golden seeds. What you buy here is yours in every garden from now on.", 15, BROWN.lightened(0.2))
	about.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(about)
	box.add_child(HSeparator.new())
	_bank_list = VBoxContainer.new()
	_bank_list.add_theme_constant_override("separation", 12)
	box.add_child(_bank_list)
	var close := Button.new()
	close.name = "CloseBank"
	close.text = "Back"
	close.custom_minimum_size = Vector2(0.0, 40.0)
	close.pressed.connect(_close_bank)
	box.add_child(close)


func _start_game() -> void:
	_start.visible = false
	player.frozen = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	Sfx.play("click")
	# Tell the player what happened while the game was closed.
	if Game.valley == "rain" and Game.stats["planted"] == 0:
		show_banner("The Rainy Hollow\n" + Balance.VALLEYS["rain"]["desc"], 8.0)
	if Game.away_report != "":
		show_banner(Game.away_report, 7.0)
		Game.away_report = ""


# ----------------------------------------------------------- building the UI --

func _make_label(text: String, font_size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	return label


func _make_panel(color: Color, padding: int = 16) -> PanelContainer:
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.set_corner_radius_all(14)
	style.set_content_margin_all(padding)
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", style)
	return panel


func _centered(panel: Control) -> void:
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(center)
	center.add_child(panel)


func _build_status() -> void:
	var panel := _make_panel(Color(0.2, 0.15, 0.12, 0.72))
	panel.position = Vector2(18.0, 18.0)
	panel.custom_minimum_size = Vector2(330.0, 0.0)
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(panel)
	_status_box = panel
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 5)
	panel.add_child(box)
	_stage_label = _make_label("", 20, CREAM)
	box.add_child(_stage_label)
	_growth_bar = ProgressBar.new()
	_growth_bar.show_percentage = false
	_growth_bar.custom_minimum_size = Vector2(0.0, 20.0)
	var fill := StyleBoxFlat.new()
	fill.bg_color = GREEN
	fill.set_corner_radius_all(8)
	var back := StyleBoxFlat.new()
	back.bg_color = Color(0.0, 0.0, 0.0, 0.4)
	back.set_corner_radius_all(8)
	_growth_bar.add_theme_stylebox_override("fill", fill)
	_growth_bar.add_theme_stylebox_override("background", back)
	box.add_child(_growth_bar)
	_growth_label = _make_label("", 15, CREAM)
	box.add_child(_growth_label)
	_mood_bar = ProgressBar.new()
	_mood_bar.show_percentage = false
	_mood_bar.custom_minimum_size = Vector2(0.0, 12.0)
	_mood_bar.max_value = 1.0
	_mood_bar.step = 0.001
	_mood_bar.value = Game.contentment
	_mood_fill = StyleBoxFlat.new()
	_mood_fill.set_corner_radius_all(6)
	var mood_back := StyleBoxFlat.new()
	mood_back.bg_color = Color(0.0, 0.0, 0.0, 0.4)
	mood_back.set_corner_radius_all(6)
	_mood_bar.add_theme_stylebox_override("fill", _mood_fill)
	_mood_bar.add_theme_stylebox_override("background", mood_back)
	box.add_child(_mood_bar)
	_mood_label = _make_label("", 15, CREAM)
	box.add_child(_mood_label)
	_variety_label = _make_label("", 15, CREAM)
	box.add_child(_variety_label)
	_craving_label = _make_label("", 15, GOLD)
	box.add_child(_craving_label)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 24)
	box.add_child(row)
	_coins_label = _make_label("", 19, GOLD)
	row.add_child(_coins_label)
	_carry_label = _make_label("", 19, CREAM)
	row.add_child(_carry_label)


func _build_hint_and_prompt() -> void:
	_hint_label = _make_label("", 19, CREAM)
	_hint_label.set_anchors_preset(Control.PRESET_TOP_WIDE)
	_hint_label.offset_left = 380.0
	_hint_label.offset_right = -30.0
	_hint_label.offset_top = 22.0
	_hint_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hint_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_hint_label.add_theme_color_override("font_outline_color", BROWN)
	_hint_label.add_theme_constant_override("outline_size", 6)
	_root.add_child(_hint_label)

	var holder := CenterContainer.new()
	holder.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	holder.offset_top = -260.0
	holder.offset_bottom = -90.0
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(holder)
	_prompt_panel = _make_panel(Color(0.2, 0.15, 0.12, 0.8), 12)
	_prompt_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.add_child(_prompt_panel)
	_prompt_label = _make_label("", 24, CREAM)
	_prompt_panel.add_child(_prompt_label)


func _build_seed_bar() -> void:
	var holder := CenterContainer.new()
	holder.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	holder.offset_top = -96.0
	holder.offset_bottom = -12.0
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(holder)
	var panel := _make_panel(Color(0.2, 0.15, 0.12, 0.6), 10)
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.add_child(panel)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 18)
	panel.add_child(row)
	row.add_child(_make_label("Seeds:", 17, CREAM.darkened(0.2)))
	# The seeds sit in a grid, so a full set of twelve wraps onto two rows.
	_seed_grid = GridContainer.new()
	_seed_grid.columns = Balance.PLANT_ORDER.size()
	_seed_grid.add_theme_constant_override("h_separation", 18)
	_seed_grid.add_theme_constant_override("v_separation", 2)
	row.add_child(_seed_grid)
	for i in Balance.PLANT_ORDER.size():
		var label := _make_label("", 18, CREAM)
		_seed_grid.add_child(label)
		_seed_labels.append(label)
	_chest_hint = _make_label("", 18, GOLD)
	row.add_child(_chest_hint)


func _build_toasts() -> void:
	_toast_box = VBoxContainer.new()
	_toast_box.set_anchors_preset(Control.PRESET_TOP_WIDE)
	_toast_box.offset_top = 110.0
	_toast_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_toast_box.alignment = BoxContainer.ALIGNMENT_BEGIN
	_root.add_child(_toast_box)


func _build_banner() -> void:
	_banner = _make_label("", 34, CREAM)
	_banner.set_anchors_preset(Control.PRESET_FULL_RECT)
	_banner.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_banner.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	_banner.offset_top = 30.0
	_banner.add_theme_color_override("font_outline_color", BROWN)
	_banner.add_theme_constant_override("outline_size", 12)
	_banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_banner.visible = false
	_root.add_child(_banner)


func _build_shop() -> void:
	_shop = _make_panel(CREAM, 22)
	_shop.custom_minimum_size = Vector2(620.0, 0.0)
	_shop.visible = false
	_centered(_shop)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	_shop.add_child(box)
	var top := HBoxContainer.new()
	box.add_child(top)
	var title := _make_label("Tinyfolk Trading", 28, BROWN)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(title)
	_shop_coins = _make_label("", 20, Color(0.7, 0.5, 0.1))
	top.add_child(_shop_coins)
	_shop_sell_button = Button.new()
	_shop_sell_button.custom_minimum_size = Vector2(0.0, 48.0)
	_shop_sell_button.add_theme_font_size_override("font_size", 18)
	_shop_sell_button.pressed.connect(func():
		var earned := Game.request_sell(Game.PLAYER_ID)
		if earned > 0:
			show_toast("Sold for %d coins." % earned))
	box.add_child(_shop_sell_button)
	box.add_child(HSeparator.new())
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(0.0, 360.0)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	box.add_child(scroll)
	_shop_list = VBoxContainer.new()
	_shop_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_shop_list.add_theme_constant_override("separation", 12)
	scroll.add_child(_shop_list)
	var close := Button.new()
	close.text = "Back to the garden  (Esc)"
	close.custom_minimum_size = Vector2(0.0, 40.0)
	close.pressed.connect(close_shop)
	box.add_child(close)


func _build_menu() -> void:
	_menu = _make_panel(CREAM, 26)
	_menu.visible = false
	_centered(_menu)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 12)
	_menu.add_child(box)
	box.add_child(_make_label("Paused", 30, BROWN))
	box.add_child(_make_label(_controls_text(), 16, BROWN.lightened(0.2)))
	box.add_child(HSeparator.new())
	box.add_child(_make_label("Settings", 22, BROWN))
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 16)
	grid.add_theme_constant_override("v_separation", 6)
	box.add_child(grid)
	_add_slider(grid, "Volume", 0.0, 1.0, Settings.volume, func(value: float): Settings.volume = value)
	_add_slider(grid, "Music", 0.0, 1.0, Settings.music_volume, func(value: float): Settings.music_volume = value)
	_add_slider(grid, "Birds and weather", 0.0, 1.0, Settings.background_volume, func(value: float): Settings.background_volume = value)
	_add_slider(grid, "Snoring", 0.0, 1.0, Settings.snore_volume, func(value: float): Settings.snore_volume = value)
	_add_slider(grid, "Mouse speed", 0.3, 3.0, Settings.mouse_speed, func(value: float): Settings.mouse_speed = value)
	_add_tick(grid, "Flip mouse up and down", Settings.invert_y, func(on: bool): Settings.invert_y = on)
	_add_tick(grid, "Fullscreen", Settings.fullscreen, func(on: bool): Settings.fullscreen = on)
	box.add_child(HSeparator.new())
	# The three buttons sit side by side, so the menu fits on a small screen.
	var buttons := HBoxContainer.new()
	buttons.add_theme_constant_override("separation", 10)
	box.add_child(buttons)
	var resume := Button.new()
	resume.text = "Keep gardening"
	resume.pressed.connect(_close_menu)
	var restart := Button.new()
	restart.text = "Start over (erases your save)"
	restart.pressed.connect(func(): Game.reset_game())
	var quit := Button.new()
	quit.text = "Save and quit"
	quit.pressed.connect(func():
		Game.save_game()
		get_tree().quit())
	for button: Button in [resume, restart, quit]:
		button.custom_minimum_size = Vector2(0.0, 44.0)
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		buttons.add_child(button)


## One row of the settings: a name and a slider. `setter` stores the new value.
func _add_slider(grid: GridContainer, title: String, low: float, high: float, value: float, setter: Callable) -> void:
	grid.add_child(_make_label(title, 17, BROWN))
	var slider := HSlider.new()
	slider.name = "Slider " + title
	slider.min_value = low
	slider.max_value = high
	slider.step = 0.05
	slider.value = value
	slider.custom_minimum_size = Vector2(260.0, 24.0)
	slider.value_changed.connect(func(new_value: float):
		setter.call(new_value)
		Settings.apply())
	grid.add_child(slider)


## One row of the settings: a name and a tick box.
func _add_tick(grid: GridContainer, title: String, on: bool, setter: Callable) -> void:
	grid.add_child(_make_label(title, 17, BROWN))
	var box := CheckBox.new()
	box.name = "Tick " + title
	box.button_pressed = on
	box.toggled.connect(func(now_on: bool):
		setter.call(now_on)
		Settings.apply())
	grid.add_child(box)


func _build_start_screen() -> void:
	_start = _make_panel(Color(0.98, 0.95, 0.86, 0.94), 30)
	_centered(_start)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 12)
	_start.add_child(box)
	var title := _make_label("MOSSBACK", 54, GREEN.darkened(0.25))
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(title)
	var pitch := _make_label("A stone giant is asleep in %s.\nGrow a garden on its back. Feed it. See what happens." % (
		Balance.VALLEYS[Game.valley]["the_name"] if Game.wakes > 0 or Game.valley != "sunny" else "the valley"), 19, BROWN)
	pitch.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(pitch)
	box.add_child(HSeparator.new())
	box.add_child(_make_label(_controls_text(), 16, BROWN.lightened(0.2)))
	var button := Button.new()
	button.text = "Start gardening" if Game.stats["planted"] == 0 else "Continue gardening"
	button.custom_minimum_size = Vector2(0.0, 52.0)
	button.add_theme_font_size_override("font_size", 22)
	button.pressed.connect(_start_game)
	box.add_child(button)
	if Game.wakes > 0:
		box.add_child(_bank_button(_start))
		# Once you have woken a giant you can move to another valley.
		for valley_id in Balance.VALLEY_ORDER:
			if valley_id != Game.valley:
				var move := _valley_button(valley_id)
				move.text = "Erase this garden and start a " + move.text.substr(0, 1).to_lower() + move.text.substr(1)
				box.add_child(move)
	player.frozen = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	if Game.skip_title:
		# Coming back from the ending: straight into the garden.
		Game.skip_title = false
		_start_game.call_deferred()


func _controls_text() -> String:
	return ("Move: W A S D          Look: mouse          Zoom: mouse wheel\n"
		+ "Run: hold Shift        Jump: Space\n"
		+ "Do things: E or left click  (hold to keep planting or picking as you walk)\n"
		+ "Place or pick up a chest: Q     Change a beetle's job: R\n"
		+ "Vine belts: V at a chest or the pot, then V where it should go\n"
		+ "Recipe book: B     At the cooking pot: E add or take, R stir, Q take back\n"
		+ "Choose seed: 1 to 9, 0, - and =, or Z and X for the next one   Pause / free the mouse: Esc")
