extends Node3D
## The starting point. Builds the world (sky, valley, giant, garden, player, stall)
## and runs the big moments: food flying into the mouth, and the growth cutscene.

const GIANT_SCRIPT := preload("res://scripts/giant.gd")
const GARDEN_SCRIPT := preload("res://scripts/garden.gd")
const PLAYER_SCRIPT := preload("res://scripts/player.gd")
const BEETLES_SCRIPT := preload("res://scripts/beetles.gd")
const BIRDS_SCRIPT := preload("res://scripts/birds.gd")
const CHUTE_SCRIPT := preload("res://scripts/chute.gd")
const POT_SCRIPT := preload("res://scripts/pot.gd")
const BELTS_SCRIPT := preload("res://scripts/belts.gd")
const VILLAGE_SCRIPT := preload("res://scripts/village.gd")
const KITCHENS_SCRIPT := preload("res://scripts/kitchens.gd")
const HELPERS_SCRIPT := preload("res://scripts/helpers.gd")
const CHESTS_SCRIPT := preload("res://scripts/chests.gd")
const HUD_SCRIPT := preload("res://scripts/hud.gd")


# The light. The sun is warm and the shade is cool and blue. If the game looks too
# dark or too pale, these are the numbers to change.
const SUN_COLOR := Color(1.0, 0.94, 0.82)
const SUN_LIGHT := 0.75            ## How bright things are in the sun.
const SHADE_COLOR := Color(0.62, 0.72, 0.92)
const SHADE_LIGHT := 0.25          ## How bright things are in the shade.
const RAIN_SUN_LIGHT := 0.4
const RAIN_SHADE_COLOR := Color(0.7, 0.76, 0.86)
const RAIN_SHADE_LIGHT := 0.34

var giant: Node3D
var garden: Node3D
var player: CharacterBody3D
var beetles: Node3D
var birds: Node3D
var chute: Node3D
var pot: Node3D
var belts: Node3D
var village: Node3D
var helpers: Node3D
var hud: CanvasLayer

var _stall: Node3D
var _signpost: Node3D
var _beard: Node3D
var _belly: Node3D          # the Belly Wetland scenery
var _belly_open: Node3D     # the part that shows once the giant has rolled
var _belly_bulge: Node3D    # the giant's belly lying over it before that
var _cutscene_camera: Camera3D
var _cutscene_running := false
var _shake := 0.0
var _clouds: Array = []
var _rain: CPUParticles3D


func _ready() -> void:
	# Only the gardener uses the engine's smoothing between movement steps
	# (see player.gd). Everything else here moves every frame already.
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_build_sky_and_light()
	_build_valley()

	giant = GIANT_SCRIPT.new()
	giant.name = "Giant"
	add_child(giant)
	giant.build(Game.giant_scale())

	garden = GARDEN_SCRIPT.new()
	garden.name = "Garden"
	garden.giant = giant
	add_child(garden)

	_build_stall()
	_build_signpost()
	_build_beard_forest()
	_build_belly_wetland()
	_place_props()

	player = PLAYER_SCRIPT.new()
	player.name = "Player"
	player.giant = giant
	player.garden = garden
	player.main = self
	add_child(player)
	place_player_at_start()

	var chests: Node3D = CHESTS_SCRIPT.new()
	chests.name = "Chests"
	chests.giant = giant
	add_child(chests)

	beetles = BEETLES_SCRIPT.new()
	beetles.name = "Beetles"
	beetles.giant = giant
	beetles.garden = garden
	add_child(beetles)

	birds = BIRDS_SCRIPT.new()
	birds.name = "Birds"
	birds.giant = giant
	birds.garden = garden
	add_child(birds)

	chute = CHUTE_SCRIPT.new()
	chute.name = "Chute"
	chute.giant = giant
	add_child(chute)
	beetles.chute = chute

	pot = POT_SCRIPT.new()
	pot.name = "Pot"
	pot.giant = giant
	add_child(pot)

	belts = BELTS_SCRIPT.new()
	belts.name = "Belts"
	belts.giant = giant
	add_child(belts)

	village = VILLAGE_SCRIPT.new()
	village.name = "Village"
	village.giant = giant
	add_child(village)

	var kitchens := KITCHENS_SCRIPT.new()
	kitchens.name = "Kitchens"
	kitchens.giant = giant
	add_child(kitchens)

	helpers = HELPERS_SCRIPT.new()
	helpers.name = "Helpers"
	helpers.giant = giant
	helpers.pot = pot
	add_child(helpers)

	_cutscene_camera = Camera3D.new()
	_cutscene_camera.fov = 60.0
	_cutscene_camera.far = 1500.0
	add_child(_cutscene_camera)

	hud = HUD_SCRIPT.new()
	hud.name = "HUD"
	hud.player = player
	add_child(hud)

	Game.fed.connect(_on_fed)
	Game.stage_changed.connect(_on_stage_changed)
	Game.craving_changed.connect(_on_craving_changed)
	Game.craving_met.connect(_on_craving_met)
	Game.craving_missed.connect(_on_craving_missed)
	Game.belly_rumbled.connect(_on_belly_rumbled)
	Game.hiccuped.connect(_on_hiccuped)
	Game.sneezed.connect(_on_sneezed)
	Game.game_reset.connect(_on_game_reset)
	Game.woke.connect(_play_wake_cutscene)


func _process(delta: float) -> void:
	# The mouth opens hopefully when anyone walks up carrying food.
	var near_mouth: bool = player.global_position.distance_to(giant.feed_spot()) < giant.feed_radius() * 1.6
	giant.mouth_wants_open = near_mouth and Game.inventory(Game.PLAYER_ID).size() > 0

	if _rain:
		var eye := get_viewport().get_camera_3d()
		if eye:
			_rain.global_position = eye.global_position + Vector3(0.0, 24.0, 0.0)

	for cloud in _clouds:
		cloud.position.x += delta * 1.5
		if cloud.position.x > 400.0:
			cloud.position.x = -400.0

	if _shake > 0.0:
		_shake = maxf(0.0, _shake - delta)
		_cutscene_camera.h_offset = randf_range(-1.0, 1.0) * _shake * 0.6
		_cutscene_camera.v_offset = randf_range(-1.0, 1.0) * _shake * 0.6


# ------------------------------------------------------- used by other scripts --

func place_player_at_start() -> void:
	var spot := GiantShape.on_surface(GiantShape.SPAWN_SPOT, giant.size)
	player.global_position = spot + Vector3(0.0, 0.5, 0.0)
	player.velocity = Vector3.ZERO
	player.face_camera(Vector3(0.0, 0.0, -1.0))
	player.snap_camera()

func stall_position() -> Vector3:
	return _stall.position

func open_shop() -> void:
	hud.open_shop()

func actor_position(actor_id: int) -> Vector3:
	if actor_id == Game.PLAYER_ID:
		return player.global_position
	if actor_id >= Game.FIRST_SNAIL_ID:
		return helpers.position_of(actor_id)
	if actor_id >= Game.FIRST_BELT_ID:
		var belt_index := actor_id - Game.FIRST_BELT_ID
		if belt_index < Game.belts.size():
			return Game.belt_point(Game.belts[belt_index]["to"]) * giant.size - Vector3(0.0, 1.8, 0.0)
		return giant.feed_spot()
	if actor_id == Game.CHUTE_ID:
		return chute.bottom_position() - Vector3(0.0, 1.4, 0.0)
	return beetles.position_of(actor_id)


func _on_game_reset() -> void:
	get_tree().reload_current_scene()


# ------------------------------------------------------------------ feeding --

func _on_fed(actor_id: int, items: Array, _growth_gained: float) -> void:
	# Throw each item in an arc into the mouth, one after another.
	var from := actor_position(actor_id) + Vector3(0.0, 1.8, 0.0)
	var shown := mini(items.size(), 14)
	for i in shown:
		var item := PlantVisuals.make_item(items[i])
		item.scale = Vector3.ONE * 1.6
		add_child(item)
		item.global_position = from
		var target: Vector3 = giant.mouth_position() + Vector3(randf_range(-2.0, 2.0), 0.0, 0.0) * giant.size
		var arc_height := 4.0 + randf() * 2.0
		var tween := item.create_tween()
		tween.tween_interval(i * 0.07)
		tween.tween_method(func(t: float):
			item.global_position = from.lerp(target, t) + Vector3.UP * sin(t * PI) * arc_height
			item.rotation.x = t * 9.0, 0.0, 1.0, 0.55)
		tween.tween_callback(item.queue_free)
	giant.chew(clampi(items.size(), 3, 12))


func _on_craving_changed() -> void:
	giant.show_craving(Game.craving)
	if Game.craving != "":
		giant.sleep_talk("...mmm... %s..." % Balance.item(Game.craving)["word"], 7.0)


func _on_craving_met() -> void:
	player.cheer()
	giant.sleep_talk("...mmm... lovely...", 5.0)


func _on_craving_missed() -> void:
	giant.sleep_talk("...never mind...", 4.0)


func _on_belly_rumbled() -> void:
	if not _cutscene_running:
		giant.belly_rumble()


func _on_sneezed(actor_id: int) -> void:
	giant.sneeze(Balance.SNEEZE_WINDUP)
	if actor_id == Game.PLAYER_ID:
		var landing := GiantShape.on_surface(GiantShape.SNEEZE_LANDING, giant.size) + Vector3(0.0, 0.3, 0.0)
		player.launch(landing, Balance.SNEEZE_ARC * giant.size, Balance.SNEEZE_WINDUP, Balance.SNEEZE_FLIGHT)


func _on_hiccuped(_loosened: int) -> void:
	if _cutscene_running:
		return
	giant.hiccup()
	player.hop(Balance.HICCUP_HOP)


# ----------------------------------------------------------- growth cutscene --

func _on_stage_changed(_new_stage: int) -> void:
	if _cutscene_running:
		return
	_play_growth_cutscene()


## The reward moment: the camera pulls far back, the giant stirs and visibly grows.
func _play_growth_cutscene() -> void:
	_cutscene_running = true
	player.frozen = true
	hud.set_cutscene(true)
	await get_tree().create_timer(1.2).timeout   # let the last bites land

	var old_size: float = giant.size
	var new_size: float = Game.giant_scale()
	var look_at_point := Vector3(0.0, 4.0, -16.0) * new_size
	var far_spot := Vector3(36.0, 17.0, -74.0) * new_size

	# 1. Pull back from the player's camera to a wide shot of the whole giant.
	_cutscene_camera.global_transform = player.camera.global_transform
	_cutscene_camera.make_current()
	var end_transform := Transform3D(Basis(), far_spot).looking_at(look_at_point)
	var tween := create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween.tween_property(_cutscene_camera, "global_transform", end_transform, 2.2)
	await tween.finished

	# 2. It stirs...
	Sfx.play("rumble", 2.0, 0.0)
	_shake = 2.0
	giant.stir(3.2)
	await get_tree().create_timer(1.3).timeout

	# 3. ...and grows. The garden, stall, beetles and player all move with it.
	Sfx.play("stage", 0.0, 0.0)
	giant.grow_to(new_size, 1.8)
	garden.rebuild()
	_place_props()
	var ratio := new_size / old_size
	beetles.rescale(ratio)
	helpers.rescale(ratio)
	var pos := player.global_position * ratio
	pos.y = maxf(pos.y, giant.surface_height(pos.x, pos.z)) + 1.0
	player.global_position = pos
	player.snap_camera()
	hud.show_stage_banner()
	if Game.stage == Balance.BELLY_STAGE:
		# The roll: the whole giant rocks over and its belly slides off the wetland.
		await get_tree().create_timer(1.6).timeout
		Sfx.play("rumble", 3.0, 0.0)
		_shake = 3.0
		giant.roll(4.0)
		giant.sleep_talk("...five more minutes...", 5.0)
		_belly_bulge.visible = true
		_belly_open.visible = true
		var slide := create_tween().set_trans(Tween.TRANS_SINE)
		slide.tween_property(_belly_bulge, "scale", Vector3(0.3, 0.6, 0.6), 3.4)
		slide.parallel().tween_property(_belly_bulge, "position:x", -9.0, 3.4)
		await get_tree().create_timer(4.0).timeout
		_belly_bulge.visible = false
		_belly_bulge.scale = Vector3.ONE
		_belly_bulge.position.x = 0.0
	await get_tree().create_timer(4.2).timeout

	# 4. Back to gardening.
	player.camera.make_current()
	_cutscene_camera.h_offset = 0.0
	_cutscene_camera.v_offset = 0.0
	player.frozen = false
	hud.set_cutscene(false)
	_cutscene_running = false
	# A very big meal can fill two stages at once. If so, play it again.
	if not is_equal_approx(giant.size, Game.giant_scale()):
		_play_growth_cutscene()


# --------------------------------------------------------------- the ending --

## The giant wakes up, stands (the garden still on its back) and walks off down
## the valley. Then the ending screen.
func _play_wake_cutscene() -> void:
	while _cutscene_running:        # a growth cutscene may still be playing
		await get_tree().create_timer(0.5).timeout
	_cutscene_running = true
	player.frozen = true
	hud.set_cutscene(true)
	await get_tree().create_timer(1.2).timeout
	var s: float = giant.size

	# 1. Pull back to a shot of the face. The ground shakes and both eyes open.
	_cutscene_camera.global_transform = player.camera.global_transform
	_cutscene_camera.make_current()
	var face_shot := Transform3D(Basis(), Vector3(30.0, 14.0, -78.0) * s).looking_at(Vector3(0.0, 6.0, -30.0) * s)
	var tween := create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween.tween_property(_cutscene_camera, "global_transform", face_shot, 2.4)
	await tween.finished
	Sfx.play("rumble", 3.0, 0.0)
	_shake = 3.0
	giant.stir(3.0)
	await get_tree().create_timer(3.2).timeout
	giant.wake_up()
	Sfx.play("stage", 0.0, 0.0)
	hud.show_banner("It is waking up!", 3.0)
	await get_tree().create_timer(1.6).timeout
	giant.sleep_talk("...oh. Good morning!", 6.0)
	await get_tree().create_timer(2.4).timeout

	# 2. A white flash hides the tidying up: helpers step off, the garden stays on.
	await hud.fade(1.0, 0.7)
	for node in [get_node("Chests"), beetles, birds, chute, pot, belts, helpers, get_node("Kitchens"), _signpost, player]:
		node.visible = false
	for index in range(Balance.BEARD_START, Game.TOTAL_TILES):
		garden.patch_root(index).visible = false
	garden.reparent(giant)
	giant.add_legs()
	player.global_position = Vector3(0.0, 1.0, 150.0) * s
	player.snap_camera()
	_cutscene_camera.global_transform = Transform3D(Basis(), Vector3(34.0, 10.0, 132.0) * s).looking_at(
		Vector3(0.0, 30.0, 0.0) * s)
	await hud.fade(0.0, 0.7)

	# 3. It heaves itself upright...
	Sfx.play("rumble", 4.0, 0.0)
	_shake = 4.0
	var rise := create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	rise.tween_method(giant.stand, 0.0, 1.0, 4.5)
	await rise.finished
	hud.show_banner("The giant is awake!\nOff it goes, garden and all.", 6.0)
	await get_tree().create_timer(1.2).timeout

	# 4. ...and stomps away down the valley.
	var base_y: float = giant.position.y
	var walk := create_tween()
	walk.tween_method(func(t: float):
		var swing := sin(t * PI * 9.0)
		giant.position = Vector3(swing * 3.0 * s, base_y + absf(swing) * 3.0 * s, -230.0 * s * t * t)
		giant.rotation.z = deg_to_rad(5.0) * swing, 0.0, 1.0, 9.0)
	for step in 9:
		Sfx.play("rumble", 0.0, 0.0)
		_shake = 1.0
		await get_tree().create_timer(1.0).timeout

	# 5. The ending screen.
	await hud.fade(1.0, 1.2)
	_cutscene_camera.h_offset = 0.0
	_cutscene_camera.v_offset = 0.0
	hud.show_ending()


# ---------------------------------------------------------------- the world --

func _build_sky_and_light() -> void:
	var sky_material := ProceduralSkyMaterial.new()
	sky_material.sky_top_color = Color(0.42, 0.66, 0.9)
	sky_material.sky_horizon_color = Color(0.9, 0.86, 0.78)
	sky_material.ground_bottom_color = Color(0.5, 0.62, 0.45)
	sky_material.ground_horizon_color = Color(0.9, 0.86, 0.78)
	sky_material.sun_angle_max = 12.0
	var sky := Sky.new()
	sky.sky_material = sky_material
	var environment := Environment.new()
	environment.background_mode = Environment.BG_SKY
	environment.sky = sky
	# Shadows are filled with a cool sky blue, and the sun is warm. Keeping the two
	# well apart is what stops the picture looking washed out.
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = SHADE_COLOR
	environment.ambient_light_energy = SHADE_LIGHT
	environment.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	environment.fog_enabled = true
	environment.fog_light_color = Color(0.78, 0.86, 0.93)
	environment.fog_density = 0.0007
	environment.fog_sky_affect = 0.0
	# A touch more colour, and a soft glow round anything that shines.
	environment.adjustment_enabled = true
	environment.adjustment_saturation = 1.12
	environment.adjustment_contrast = 1.04
	environment.glow_enabled = true
	environment.glow_intensity = 0.5
	environment.glow_bloom = 0.0
	environment.glow_hdr_threshold = 1.0
	var rainy: bool = Game.valley == "rain"
	if rainy:
		# The Rainy Hollow: a grey sky, thicker mist and a dimmer sun.
		sky_material.sky_top_color = Color(0.45, 0.5, 0.58)
		sky_material.sky_horizon_color = Color(0.7, 0.73, 0.76)
		sky_material.ground_horizon_color = Color(0.7, 0.73, 0.76)
		environment.fog_light_color = Color(0.68, 0.72, 0.76)
		environment.fog_density = 0.003
		environment.ambient_light_color = RAIN_SHADE_COLOR
		environment.ambient_light_energy = RAIN_SHADE_LIGHT
		environment.adjustment_saturation = 0.95
	var world := WorldEnvironment.new()
	world.environment = environment
	add_child(world)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48.0, 140.0, 0.0)
	sun.light_color = SUN_COLOR
	sun.light_energy = SUN_LIGHT
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 160.0
	if rainy:
		sun.light_color = Color(0.82, 0.88, 0.95)
		sun.light_energy = RAIN_SUN_LIGHT
	add_child(sun)
	if rainy:
		# Rain that follows the camera, so it is always raining where you look.
		_rain = CPUParticles3D.new()
		_rain.amount = 700
		_rain.lifetime = 1.1
		_rain.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
		_rain.emission_box_extents = Vector3(45.0, 1.0, 45.0)
		_rain.direction = Vector3(0.12, -1.0, 0.0)
		_rain.spread = 2.0
		_rain.gravity = Vector3.ZERO
		_rain.initial_velocity_min = 38.0
		_rain.initial_velocity_max = 46.0
		var drop := BoxMesh.new()
		drop.size = Vector3(0.05, 1.3, 0.05)
		_rain.mesh = drop
		var wet := StandardMaterial3D.new()
		wet.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		wet.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		wet.albedo_color = Color(0.85, 0.9, 1.0, 0.45)
		_rain.material_override = wet
		add_child(_rain)


func _build_valley() -> void:
	var random := RandomNumberGenerator.new()
	random.seed = 4
	# Grass
	var plane := PlaneMesh.new()
	plane.size = Vector2(1600.0, 1600.0)
	var ground := MeshInstance3D.new()
	ground.mesh = plane
	ground.material_override = Build.mat(GIANT_SCRIPT.GRASS)
	ground.position.y = -0.02
	add_child(ground)
	# Hills around the valley
	for i in 14:
		var angle := TAU * i / 14.0 + random.randf() * 0.2
		var distance := 300.0 + random.randf() * 120.0
		var radius := 90.0 + random.randf() * 80.0
		var green := Color(0.3, 0.5, 0.33).lerp(Color(0.4, 0.58, 0.5), random.randf())
		if Game.valley == "rain":
			green = green.lerp(Color(0.4, 0.48, 0.55), 0.6)
		Build.sphere(self, radius, green, Vector3(cos(angle) * distance, -radius * 0.25, sin(angle) * distance),
			Vector3(1.0, 0.5 + random.randf() * 0.3, 1.0), 0.0, 16)
	# Trees. Normal-sized ones, to show how huge the giant is.
	var rainy := Game.valley == "rain"
	for i in 170:
		var spot := Vector3(random.randf_range(-230.0, 230.0), 0.0, random.randf_range(-230.0, 230.0))
		if absf(spot.x) < 45.0 and absf(spot.z) < 95.0:
			continue   # keep the giant's bed clear
		var kind: String = ["CommonTree", "PineTree", "BirchTree", "CommonTree"][random.randi() % 4]
		var leaf := Color(0.3, 0.55, 0.3).lerp(Color(0.52, 0.7, 0.32), random.randf())
		if rainy:
			leaf = leaf.lerp(Color(0.35, 0.45, 0.45), 0.45)
		Models.place(self, "nature/%s_%d.glb" % [kind, 1 + random.randi() % 5], spot,
			random.randf_range(1.5, 2.5), random.randf() * TAU, {"Green": leaf, "DarkGreen": leaf.darkened(0.2)})
	# Bushes, mossy rocks and the odd fallen log around the edge of the giant's bed.
	for i in 60:
		var spot := Vector3(random.randf_range(-75.0, 75.0), 0.0, random.randf_range(-130.0, 130.0))
		if absf(spot.x) < 47.0 and absf(spot.z) < 97.0:
			continue
		var pick := random.randi() % 10
		if pick < 4:
			Models.place(self, "nature/Bush_%d.glb" % (1 + pick % 2), spot, random.randf_range(1.0, 1.8), random.randf() * TAU)
		elif pick < 8:
			Models.place(self, "nature/Rock_Moss_%d.glb" % [2, 3, 5, 6][pick - 4], spot, random.randf_range(1.5, 3.0), random.randf() * TAU)
		elif pick == 8:
			Models.place(self, "nature/WoodLog_Moss.glb", spot, 1.4, random.randf() * TAU)
		else:
			Models.place(self, "nature/TreeStump_Moss.glb", spot, 1.5, random.randf() * TAU)
	# Wildflowers and tufts of grass in front of the face
	for i in 110:
		var spot := Vector3(random.randf_range(-45.0, 45.0), 0.0, random.randf_range(-120.0, -58.0))
		if i % 3 == 2:
			Models.place(self, "nature/%s.glb" % ["Grass", "Grass_2", "Grass_Short"][(i / 3) % 3], spot,
				random.randf_range(0.8, 1.3), random.randf() * TAU)
		else:
			var petal: Color = [Color(1.0, 0.85, 0.3), Color(1.0, 0.6, 0.7), Color(0.95, 0.95, 1.0), Color(0.7, 0.6, 1.0)][i % 4]
			Models.place(self, "nature/Flowers.glb", spot, random.randf_range(0.9, 1.5), random.randf() * TAU,
				{"Cyan": petal, "Yellow": Color(1.0, 0.8, 0.3)})
	# Clouds
	for i in 9:
		var cloud := Models.place(self, "village/cloud_%s.gltf" % ("big" if i % 3 != 2 else "small"),
			Vector3(random.randf_range(-400.0, 400.0), random.randf_range(90.0, 140.0), random.randf_range(-350.0, 350.0)),
			random.randf_range(13.0, 20.0), random.randf() * TAU)
		if rainy:
			Models.tint(cloud, Color(0.55, 0.57, 0.62))
		_clouds.append(cloud)


func _build_stall() -> void:
	_stall = Node3D.new()
	_stall.name = "Stall"
	add_child(_stall)
	var wood := Color(0.62, 0.44, 0.28)
	# The tinyfolk market: a stall with a stripy awning and crates of goods.
	# (The model's front faces the other way, so it is turned round.)
	Models.place(_stall, "village/building_market_yellow.gltf", Vector3(0.0, 0.0, 0.3), 3.0, PI)
	Models.place(_stall, "village/barrel.gltf", Vector3(3.3, 0.0, 0.6), 5.0)
	Models.place(_stall, "village/sack.gltf", Vector3(3.2, 0.0, -0.5), 6.0, 0.8)
	Models.place(_stall, "village/wheelbarrow.gltf", Vector3(-3.6, 0.0, -2.4), 4.5, 2.2)
	# The tinyfolk trader, in a pointy hat
	var trader := Characters.make("wizard", 1.3)
	trader.position = Vector3(1.9, 0.0, -1.3)
	trader.rotation.y = PI    # facing the customers
	_stall.add_child(trader)
	var sign_text := Build.label(_stall, "TINYFOLK TRADING\nfood bought, tools sold", Vector3(0.0, 4.2, 0.0), 40,
		Color(1.0, 0.95, 0.8))
	# A notice from the neighbours
	var board := Node3D.new()
	board.position = Vector3(-3.4, 0.0, 0.4)
	board.rotation_degrees.y = 20.0
	_stall.add_child(board)
	Build.cylinder(board, 0.06, 0.06, 1.6, wood.darkened(0.2), Vector3(0.0, 0.8, 0.0))
	Build.box(board, Vector3(1.5, 0.9, 0.08), Color(0.95, 0.92, 0.8), Vector3(0.0, 1.6, 0.0))
	var notice := Build.label(board, "NOTICE\nSnoring complaints\ngo in the box.\nThe box is full.", Vector3(0.0, 1.6, -0.06),
		26, Color(0.25, 0.2, 0.18), false)
	notice.pixel_size = 0.006
	notice.outline_size = 0
	notice.rotation_degrees.y = 180.0


## The Beard Forest scenery: the giant's mossy beard spilling onto the ground, with
## ferns and toadstools around the edge. Built at size 1 and scaled with the giant.
func _build_beard_forest() -> void:
	_beard = Node3D.new()
	_beard.name = "BeardForest"
	add_child(_beard)
	var random := RandomNumberGenerator.new()
	random.seed = 9
	var center := GiantShape.BEARD_CENTER
	var beard_light := Color(0.62, 0.72, 0.5)
	var beard_dark := Color(0.4, 0.55, 0.36)
	# Strands of beard running from the chin out to the forest floor.
	for i in 7:
		var t := i / 6.0
		var spot := Vector3(-2.0, 0.0, -39.5).lerp(center + Vector3(0.0, 0.0, -1.0), t)
		Build.sphere(_beard, 3.0 + 3.5 * t, beard_light.lerp(beard_dark, t),
			spot + Vector3(0.0, 0.002 * i, 0.0), Vector3(1.0, 0.012, 1.0), 0.0, 12)
	# A soft, shady floor under the patches.
	Build.sphere(_beard, 9.5, beard_dark, center + Vector3(0.0, 0.03, 0.0), Vector3(1.0, 0.005, 0.7), 0.0, 16)
	# Ferns and toadstools around the edge.
	for i in 16:
		var angle := TAU * i / 16.0
		var spot := center + Vector3(cos(angle) * random.randf_range(8.5, 10.5), 0.0,
			sin(angle) * random.randf_range(6.0, 7.5))
		if i % 2 == 0:
			# A toadstool as tall as the gardener.
			Models.place(_beard, "crops/Mushroom_4.glb", spot, random.randf_range(3.0, 6.0), random.randf() * TAU)
		else:
			Models.place(_beard, "nature/Plant_%d.glb" % [1, 3, 4][i % 3], spot, random.randf_range(1.0, 1.6),
				random.randf() * TAU, {"Green": beard_light.darkened(0.1), "DarkGreen": beard_dark})
	# A sign from the tinyfolk
	var wood := Color(0.62, 0.44, 0.28)
	var post := Node3D.new()
	post.position = center + Vector3(6.5, 0.0, 5.5)
	post.rotation_degrees.y = 160.0
	_beard.add_child(post)
	Build.cylinder(post, 0.08, 0.1, 2.0, wood.darkened(0.2), Vector3(0.0, 1.0, 0.0))
	Build.box(post, Vector3(2.6, 0.9, 0.1), wood.lightened(0.2), Vector3(0.0, 1.9, 0.0))
	for facing in [0.0, 180.0]:
		var text := Build.label(post, "THE BEARD FOREST\nShady and damp. Moss and\nGlowcaps love it. Do not tug.",
			Vector3(0.0, 1.9, 0.06 if facing == 0.0 else -0.06), 30, Color(0.25, 0.18, 0.12), false)
		text.pixel_size = 0.006
		text.outline_size = 0
		text.rotation_degrees.y = facing


## The Belly Wetland: a muddy, puddly patch of ground beside the giant. Until the
## giant rolls over, its belly lies on top of it.
func _build_belly_wetland() -> void:
	_belly = Node3D.new()
	_belly.name = "BellyWetland"
	add_child(_belly)
	var center := GiantShape.BELLY_CENTER
	_belly_bulge = Node3D.new()
	_belly_bulge.position = Vector3.ZERO
	_belly.add_child(_belly_bulge)
	Rocks.boulder(_belly_bulge, 9.0, GIANT_SCRIPT.STONE, center + Vector3(-4.0, 0.5, 0.0), Vector3(1.25, 0.5, 1.2), 90, 0.04, 0.35, 3)
	_belly_open = Node3D.new()
	_belly.add_child(_belly_open)
	var mud := Color(0.36, 0.42, 0.3)
	var water := Color(0.45, 0.7, 0.85)
	Build.sphere(_belly_open, 9.5, mud, center + Vector3(0.0, 0.03, 0.0), Vector3(0.85, 0.004, 1.0), 0.0, 16)
	var random := RandomNumberGenerator.new()
	random.seed = 77
	for i in 9:
		var angle := random.randf() * TAU
		var far := random.randf_range(6.6, 8.6)
		var spot := center + Vector3(cos(angle) * far * 0.85, 0.05, sin(angle) * far)
		Build.sphere(_belly_open, random.randf_range(0.8, 1.5), water, spot, Vector3(1.0, 0.02, 0.8), 0.15, 10)
		# Reeds and a lily pad by each puddle.
		for k in 3:
			var reed := spot + Vector3(random.randf_range(-1.0, 1.0), 0.0, random.randf_range(-1.0, 1.0))
			Models.place(_belly_open, "nature/Grass%s.glb" % ["", "_2"][k % 2], reed, random.randf_range(1.2, 2.0),
				random.randf() * TAU, {"Green": Color(0.45, 0.62, 0.3)})
		Models.place(_belly_open, "crops/Lilypad.glb", spot + Vector3(0.3, 0.05, 0.2), 0.8, random.randf() * TAU,
			{"Green": Color(0.4, 0.7, 0.4), "Pink": Color(1.0, 0.7, 0.85)})
	# Two willows lean over the water.
	Models.place(_belly_open, "nature/Willow_1.glb", center + Vector3(8.5, 0.0, -6.5), 1.8, 0.6)
	Models.place(_belly_open, "nature/Willow_3.glb", center + Vector3(9.0, 0.0, 7.0), 1.7, 2.4)
	var wood := Color(0.62, 0.44, 0.28)
	var post := Node3D.new()
	post.position = center + Vector3(0.0, 0.0, -8.5)
	_belly_open.add_child(post)
	Build.cylinder(post, 0.08, 0.1, 2.0, wood.darkened(0.2), Vector3(0.0, 1.0, 0.0))
	Build.box(post, Vector3(2.8, 0.9, 0.1), wood.lightened(0.2), Vector3(0.0, 1.9, 0.0))
	for facing in [0.0, 180.0]:
		var text := Build.label(post, "THE BELLY WETLAND\nSunny and always wet.\nMind the belly button.",
			Vector3(0.0, 1.9, 0.06 if facing == 0.0 else -0.06), 30, Color(0.25, 0.18, 0.12), false)
		text.pixel_size = 0.006
		text.outline_size = 0
		text.rotation_degrees.y = facing


func _build_signpost() -> void:
	_signpost = Node3D.new()
	add_child(_signpost)
	var wood := Color(0.62, 0.44, 0.28)
	Build.cylinder(_signpost, 0.08, 0.1, 2.2, wood.darkened(0.2), Vector3(0.0, 1.1, 0.0))
	Build.box(_signpost, Vector3(2.6, 0.9, 0.1), wood.lightened(0.2), Vector3(0.0, 2.0, 0.0))
	for facing in [0.0, 180.0]:
		var text := Build.label(_signpost, "MOUTH: straight ahead,\nthen down an arm.\n(Or over the head,\nif you are brave.)",
			Vector3(0.0, 2.0, 0.0), 30, Color(0.25, 0.18, 0.12), false)
		text.pixel_size = 0.006
		text.outline_size = 0
		text.rotation_degrees.y = facing
		text.position.z = 0.06 if facing == 0.0 else -0.06


## Puts the stall and signpost where they belong for the giant's current size.
func _place_props() -> void:
	_stall.position = GiantShape.STALL_SPOT * giant.size
	_stall.rotation_degrees.y = 200.0
	_beard.scale = Vector3.ONE * giant.size
	_belly.scale = Vector3.ONE * giant.size
	_belly_open.visible = Game.stage >= Balance.BELLY_STAGE
	_belly_bulge.visible = not _belly_open.visible
	_signpost.position = GiantShape.on_surface(Vector3(4.5, 0.0, -1.0), giant.size)
