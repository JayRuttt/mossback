extends CharacterBody3D
## The tiny gardener: walking, the follow camera, and the E key.
## Notice that this script never changes coins or plants itself. It asks the
## Game script to do it (Game.request_plant and friends) and says who is asking.

const WALK_SPEED := 8.0
const SPRINT_MULTIPLIER := 1.5
const BOOTS_MULTIPLIER := 1.3
const JUMP_SPEED := 9.5
const GRAVITY := 24.0
# --- How moving feels. These are the numbers to play with. ---
const ACCELERATION := 55.0    # How quickly you get up to speed (bigger is snappier).
const BRAKING := 50.0         # How quickly you stop when you let go of the keys.
const AIR_CONTROL := 18.0     # How much you can steer while in the air.
const FALL_GRAVITY := 34.0    # Falling is a bit quicker than rising, so jumps feel crisp.
const COYOTE_TIME := 0.12     # You can still jump this long after walking off an edge.
const JUMP_BUFFER := 0.12     # Pressing jump just before you land still counts.
const JUMP_CUT := 0.45        # Let go of jump early and you keep this much upward speed.
const CAMERA_FOLLOW := 16.0   # How tightly the camera follows you sideways (bigger is tighter).
const CAMERA_FOLLOW_UP := 8.0 # The same for up and down. Softer, so jumps do not shake the view.
const CAMERA_ZOOM_SPEED := 10.0
const CAMERA_FOV := 65.0
const SPRINT_FOV := 6.0       # The view widens by this much when you sprint.
const MOUSE_SENSITIVITY := 0.003
const REACH := 2.4            # How close you need to be to a soil patch.
const HEIGHT := 1.45          # How tall the gardener stands, in metres.
## The ground speed that the running animation looks right at. Above this the
## animation is played faster.
const RUN_ANIMATION_SPEED := 6.5
## The arm animation that goes with each thing the E key can do.
const ACTION_ANIMATIONS := {
	"plant": "Interact", "harvest": "PickUp", "water": "Use_Item", "feed": "Throw",
	"store": "Interact", "take": "Interact", "chute": "Throw", "bird": "Interact",
	"kitchen_add": "Interact", "kitchen_take": "Interact", "village_give": "Interact",
	"pot_add": "Throw", "pot_stir": "Interact", "pot_take": "Interact",
}

var actor_id: int = Game.PLAYER_ID
var frozen := false           ## True during cutscenes and menus.
var selected_seed := "moss"
var belt_start: Dictionary = {}   ## The end a half-laid vine belt starts from, or empty.
var prompt_text := ""         ## What the E key would do right now (shown by the HUD).
var prompt_usable := false

# Set by main.gd
var giant: Node3D
var garden: Node3D
var main: Node

var camera: Camera3D
var _camera_yaw: Node3D
var _spring: SpringArm3D
var _visual: Node3D
var _model: Node3D            # the real character model (see characters.gd)
var _anim: AnimationTree      # blends its animations: standing, walking, running, jumping
var _action_anim: AnimationNodeAnimation
var _air_blend := 0.0
var _air_time := 0.0          # how long since your feet last touched the ground
var _jump_wanted := 0.0       # counts down after jump is pressed
var _jumping := false         # true from your own jump until you land
var _can_cut_jump := false
var _stretch := 0.0           # squash (below 0) and stretch (above 0) of the body
var _stretch_speed := 0.0
var _step := 0.0              # counts up to the next footstep
var _camera_spot := Vector3.ZERO   # where the camera is looking, which trails the gardener
var _camera_dip := 0.0        # the camera sinks a little when you land
var _zoom := 9.0              # how far back the camera wants to be
var _face_spot := Vector3.ZERO     # the thing you just used, to turn towards
var _face_time := 0.0
var _stack: Node3D
var _stack_shown: Array = []
var _action := {}
var _repeat_timer := 0.0
var _time := 0.0
var _flight := {}             # filled in while a sneeze is carrying you through the air


func _ready() -> void:
	# The game works out movement 60 times a second. This setting lets the
	# gardener glide between those steps, so it looks smooth on any screen.
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_ON
	floor_max_angle = deg_to_rad(52.0)
	floor_snap_length = 0.6
	floor_constant_speed = true   # the same speed uphill and downhill
	_build_body()
	_build_camera()


# ------------------------------------------------------------------ movement --

func _physics_process(delta: float) -> void:
	_time += delta
	if is_flying():
		_fly(delta)
		return
	var on_floor := is_on_floor()
	if on_floor:
		_air_time = 0.0
		_jumping = false
	else:
		_air_time += delta
		velocity.y -= (GRAVITY if velocity.y > 0.0 else FALL_GRAVITY) * delta
		velocity.y = maxf(velocity.y, -45.0)

	var input := Vector2.ZERO
	_jump_wanted = maxf(0.0, _jump_wanted - delta)
	if not frozen:
		input = Input.get_vector("move_left", "move_right", "move_forward", "move_back")
		# Jumping is forgiving: a press just before landing, or just after walking
		# off an edge, still works.
		if Input.is_action_just_pressed("jump"):
			_jump_wanted = JUMP_BUFFER
		if _jump_wanted > 0.0 and _air_time <= COYOTE_TIME and not _jumping:
			_jump()
		# Tap jump for a small hop, hold it for a full one.
		if _can_cut_jump and velocity.y > 0.0 and not Input.is_action_pressed("jump"):
			velocity.y *= JUMP_CUT
			_can_cut_jump = false

	# Move relative to where the camera is looking.
	var direction := Vector3(input.x, 0.0, input.y).rotated(Vector3.UP, _camera_yaw.rotation.y)
	var speed := WALK_SPEED
	if Game.has_upgrade("boots"):
		speed *= BOOTS_MULTIPLIER
	if Input.is_action_pressed("sprint") and not frozen:
		speed *= SPRINT_MULTIPLIER
	# Speed up and slow down quickly but not instantly, so it has a little weight.
	var moving := Vector2(velocity.x, velocity.z)
	var wanted := Vector2(direction.x, direction.z) * speed
	var rate := AIR_CONTROL
	if on_floor:
		rate = ACCELERATION if wanted.length() > 0.1 else BRAKING
		if moving.dot(wanted) < 0.0:
			rate *= 2.0    # turning right around is extra quick
	moving = moving.move_toward(wanted, rate * delta)
	velocity.x = moving.x
	velocity.z = moving.y
	var fall_speed := -velocity.y
	move_and_slide()
	if is_on_floor() and not on_floor and _air_time > 0.1:
		_land(fall_speed)

	# Fell out of the world somehow? Pop back onto the giant.
	if global_position.y < -30.0 or global_position.length() > 400.0:
		main.place_player_at_start()

	_animate(delta, direction)


func _jump() -> void:
	velocity.y = JUMP_SPEED
	_jumping = true
	_can_cut_jump = true
	_jump_wanted = 0.0
	_stretch_speed = 3.5      # stretch tall for a moment
	Effects.burst(main, global_position, Effects.DUST, 5, 1.8, 0.14, 0.25)
	Sfx.play("jump", -14.0, 0.1)


## Feet back on the ground. `fall_speed` is how fast you were coming down.
func _land(fall_speed: float) -> void:
	var hard := clampf(fall_speed / 22.0, 0.0, 1.0)
	_stretch_speed = -(2.5 + 5.0 * hard)   # squash down
	_camera_dip = 0.1 + 0.35 * hard
	Effects.burst(main, global_position, Effects.DUST, 6 + int(9.0 * hard), 2.0 + 2.0 * hard, 0.16, 0.2)
	Sfx.play("land", lerpf(-16.0, -7.0, hard), 0.1)


func _animate(delta: float, direction: Vector3) -> void:
	var ground_speed := Vector2(velocity.x, velocity.z).length()
	_face_time -= delta
	if direction.length() > 0.1:
		var target := atan2(-direction.x, -direction.z)
		_visual.rotation.y = lerp_angle(_visual.rotation.y, target, minf(1.0, delta * 12.0))
	elif _face_time > 0.0:
		# Standing still and just used something: turn to look at it.
		var to_it := _face_spot - global_position
		if Vector2(to_it.x, to_it.z).length() > 0.3:
			_visual.rotation.y = lerp_angle(_visual.rotation.y, atan2(-to_it.x, -to_it.z), minf(1.0, delta * 14.0))
	# Squash and stretch: a springy wobble when you jump and land.
	_stretch_speed += (-_stretch * 260.0 - _stretch_speed * 18.0) * delta
	_stretch = clampf(_stretch + _stretch_speed * delta, -0.35, 0.35)
	var tall := 1.0 + _stretch
	_visual.scale = Vector3(1.0 / sqrt(tall), tall, 1.0 / sqrt(tall))
	# Footsteps, in time with the legs.
	if is_on_floor() and ground_speed > 2.0:
		_step += delta * clampf(ground_speed / RUN_ANIMATION_SPEED, 1.0, 2.4) / 0.4
		if _step >= 1.0:
			_step -= 1.0
			Sfx.play("step", -19.0, 0.2)
			if ground_speed > WALK_SPEED * 1.2:
				Effects.burst(main, global_position, Effects.DUST, 2, 1.0, 0.13, 0.3)
	else:
		_step = 0.5
	# Lean into a run a little.
	_visual.rotation.x = lerpf(_visual.rotation.x, -ground_speed * 0.008, minf(1.0, delta * 8.0))
	# The model's own animations. 0 is standing, 1 is walking, 2 is running.
	_anim.set("parameters/move/blend_position", clampf(ground_speed / (WALK_SPEED * 0.5), 0.0, 2.0))
	# Faster feet at higher speeds, so they slide as little as possible.
	_anim.set("parameters/speed/scale", clampf(ground_speed / RUN_ANIMATION_SPEED, 1.0, 2.4))
	_air_blend = move_toward(_air_blend, 0.0 if is_on_floor() else 1.0, delta * 6.0)
	_anim.set("parameters/in_air/blend_amount", _air_blend)
	# The stack of food on your head sways more the faster you go.
	var sway := 0.01 + ground_speed * 0.004
	for i in _stack.get_child_count():
		var item: Node3D = _stack.get_child(i)
		item.position.x = sin(_time * 3.0 + i * 0.45) * sway * i
		item.position.z = cos(_time * 2.3 + i * 0.6) * sway * i


# -------------------------------------------------------------------- camera --

func _unhandled_input(event: InputEvent) -> void:
	if Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		return
	if event is InputEventMouseMotion:
		var speed: float = MOUSE_SENSITIVITY * Settings.mouse_speed
		_camera_yaw.rotation.y -= event.relative.x * speed
		_spring.rotation.x = clampf(_spring.rotation.x - event.relative.y * speed * (-1.0 if Settings.invert_y else 1.0),
			deg_to_rad(-75.0), deg_to_rad(25.0))
	elif event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP:
			_zoom = maxf(3.0, _zoom - 1.5)
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_zoom = minf(24.0, _zoom + 1.5)


## Moves the camera every frame. It trails a little behind the gardener, which
## hides small bumps and makes moving feel smooth.
func _follow_camera(delta: float) -> void:
	var want := get_global_transform_interpolated().origin + Vector3(0.0, 1.5, 0.0)
	if _camera_spot.distance_to(want) > 15.0:
		_camera_spot = want    # moved a long way at once: do not drift after it
	var side := 1.0 - exp(-CAMERA_FOLLOW * delta)
	var up := 1.0 - exp(-(CAMERA_FOLLOW if is_flying() else CAMERA_FOLLOW_UP) * delta)
	_camera_spot.x = lerpf(_camera_spot.x, want.x, side)
	_camera_spot.z = lerpf(_camera_spot.z, want.z, side)
	_camera_spot.y = lerpf(_camera_spot.y, want.y, up)
	_camera_dip = lerpf(_camera_dip, 0.0, 1.0 - exp(-9.0 * delta))
	_camera_yaw.global_position = _camera_spot - Vector3(0.0, _camera_dip, 0.0)
	# Zooming glides instead of jumping, and sprinting widens the view a touch.
	_spring.spring_length = lerpf(_spring.spring_length, _zoom, 1.0 - exp(-CAMERA_ZOOM_SPEED * delta))
	var ground_speed := Vector2(velocity.x, velocity.z).length()
	var rush := clampf((ground_speed - WALK_SPEED * 1.15) / (WALK_SPEED * 0.3), 0.0, 1.0)
	camera.fov = lerpf(camera.fov, CAMERA_FOV + SPRINT_FOV * rush, 1.0 - exp(-5.0 * delta))


## Puts the camera straight on the gardener, with no trailing. Used after the
## gardener is moved somewhere else in one go.
func snap_camera() -> void:
	reset_physics_interpolation()
	_camera_spot = global_position + Vector3(0.0, 1.5, 0.0)
	_camera_dip = 0.0
	if _camera_yaw:
		_camera_yaw.global_position = _camera_spot


# --------------------------------------------------------------- the E key --

func _process(delta: float) -> void:
	_follow_camera(delta)
	_refresh_stack()
	if frozen or is_flying():
		prompt_text = ""
		return

	for i in Balance.SEED_KEYS.size():
		var plant_id: String = Balance.PLANT_ORDER[i]
		if Input.is_action_just_pressed("seed_%d" % (i + 1)):
			if Game.is_seed_unlocked(plant_id):
				selected_seed = plant_id
				Sfx.play("click")
			else:
				Game.toast.emit("You don't have those seeds yet. Try the stall.")

	# Z and X step back and forth through the seeds you own.
	for step in [-1, 1]:
		if Input.is_action_just_pressed("seed_prev" if step < 0 else "seed_next"):
			var owned: Array = []
			for plant_id in Balance.PLANT_ORDER:
				if Game.is_seed_unlocked(plant_id):
					owned.append(plant_id)
			selected_seed = owned[posmod(owned.find(selected_seed) + step, owned.size())]
			Sfx.play("click")

	var at_pot := _at_pot()
	if Input.is_action_just_pressed("place"):
		if at_pot and not Game.pot_items.is_empty():
			Game.request_pot_tip(actor_id)
		else:
			_place_or_pick_up_chest()

	# Beetles: the nearest one listens for orders, and R gives it its next job.
	if main.beetles:
		main.beetles.listening = main.beetles.nearest(global_position, Balance.BEETLE_TALK_REACH)
		if Input.is_action_just_pressed("beetle_job"):
			if at_pot:
				Game.request_pot_stir(actor_id)
			elif _at_board():
				Game.request_village_skip(actor_id)
			elif _kitchen_here() != "":
				Game.request_kitchen_order(actor_id, _kitchen_here())
			elif main.helpers and main.helpers.snail_near(global_position) >= 0:
				Game.request_set_snail_region(actor_id, main.helpers.snail_near(global_position))
			elif _at_hopper() and Game.has_upgrade("cooking_pot"):
				Game.request_toggle_chute_target(actor_id)
			elif main.beetles.listening >= 0:
				Game.request_set_beetle_job(actor_id, main.beetles.listening)
			elif Game.upgrade_count("beetle") > 0:
				Game.toast.emit("Walk up to a beetle first, then press R to change its job.")

	_action = _find_action()
	prompt_text = _action.get("text", "")
	prompt_usable = _action.get("type", "none") != "none"
	if Game.upgrade_count("vine_belt") > 0:
		if Input.is_action_just_pressed("belt"):
			_press_belt()
		var hint := _belt_hint()
		if hint != "":
			prompt_text = hint if prompt_text == "" else prompt_text + "\n" + hint

	_repeat_timer -= delta
	var kind: String = _action.get("type", "none")
	if kind == "none":
		# Pressed E with nothing in reach? Say why, so it never feels broken.
		if Input.is_action_just_pressed("interact") and prompt_text == "" \
				and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
			Game.toast.emit("Nothing to do here. Stand on a soil patch, at the mouth, or by the stall.")
		return
	# Tap E for anything. Holding E keeps planting, picking and watering as you walk.
	var holdable := kind in ["plant", "harvest", "water"]
	var pressed := Input.is_action_just_pressed("interact")
	if holdable and Input.is_action_pressed("interact") and _repeat_timer <= 0.0:
		pressed = true
	if pressed:
		_repeat_timer = 0.2
		_do_action()


## Works out what the E key should do, based on what is nearby.
func _find_action() -> Dictionary:
	var here := global_position

	# 1. A soil patch?
	var nearest := -1
	var nearest_distance := REACH
	for i in Game.unlocked_tiles():
		var spot: Vector3 = garden.tile_position(i)
		var distance := Vector2(here.x - spot.x, here.z - spot.z).length()
		if distance < nearest_distance and absf(here.y - spot.y) < 3.0:
			nearest = i
			nearest_distance = distance
	if nearest >= 0:
		var tile: Dictionary = Game.tiles[nearest]
		if tile["plant"] == "":
			var problem := Game.why_not_plant(nearest, selected_seed)
			if problem != "":
				return {"type": "none", "text": problem + " Pick another seed."}
			var text := "Plant %s" % Balance.PLANTS[selected_seed]["name"]
			for note in Game.plant_notes(nearest, selected_seed):
				text += "\n" + note
			return {"type": "plant", "tile": nearest, "text": text}
		var plant_name: String = Balance.PLANTS[tile["plant"]]["name"]
		if tile["progress"] >= 1.0:
			if Game.is_full(actor_id):
				return {"type": "none", "text": "Hands full! Feed the giant or sell at the stall."}
			return {"type": "harvest", "tile": nearest, "text": ("Pick %s (shaken loose: bonus!)" if Game.is_tile_loose(nearest) else "Pick %s") % plant_name}
		if Game.has_upgrade("watering_can") and not Game.has_upgrade("sprinkler") and tile["water"] < 10.0:
			var water_text := "Water the %s" % plant_name
			if tile["water"] <= 0.0 and Balance.PLANTS[tile["plant"]].get("thirsty", false):
				water_text += "\nThirsty: it will not grow until the soil is wet"
			return {"type": "water", "tile": nearest, "text": water_text}
		var growing := "%s is growing... %d%%" % [plant_name, int(tile["progress"] * 100.0)]
		for note in Game.plant_notes(nearest, tile["plant"]):
			growing += "\n" + note
		return {"type": "none", "text": growing}

	# 2. A storage chest?
	var chest := _nearest_chest()
	if chest >= 0:
		var stored: int = Game.chests[chest]["items"].size()
		if carried_count() > 0:
			return {"type": "store", "chest": chest, "text": "Put %d in the chest" % carried_count()}
		if stored > 0:
			return {"type": "take", "chest": chest, "text": "Take food from the chest (%d inside)" % stored}
		return {"type": "none", "text": "An empty chest. Press Q to pick it up."}

	# The top of the vine chute?
	if _at_hopper():
		var where := "the cooking pot" if Game.chute_to_pot else "the mouth"
		var switch := ""
		if Game.has_upgrade("cooking_pot"):
			switch = "\n[R] send it to %s instead" % ("the mouth" if Game.chute_to_pot else "the cooking pot")
		if carried_count() > 0:
			return {"type": "chute", "text": "Drop %d down the vine chute to %s" % [carried_count(), where] + switch}
		return {"type": "none", "text": "The vine chute. Food dropped in here rolls down to %s." % where + switch}

	# A seed bird's perch?
	if main.birds:
		var region: String = main.birds.perch_near(here, Balance.BIRD_PERCH_REACH)
		if region != "":
			var choices := Game.bird_choices(region)
			var next: String = choices[(choices.find(Game.bird_crop(region)) + 1) % choices.size()]
			return {"type": "bird", "region": region, "text": "Tell the seed bird to sow: %s" % (
				Balance.PLANTS[next]["name"] if next != "" else "nothing (rest)")}

	# The village notice board?
	if _at_board() and not Game.village_request.is_empty():
		var wanted: Dictionary = Game.village_request
		var have: int = Game.inventory(actor_id).count(wanted["item"])
		var ask := "%s would like %d x %s (%d given). Pays %d coins." % [wanted["who"], wanted["need"],
			Balance.item_name(wanted["item"]), wanted["given"], Game.village_reward()]
		var more := "\n[R] ask for a different request"
		if have > 0:
			return {"type": "village_give", "text": "Hand over %d x %s\n%s%s" % [
				mini(have, wanted["need"] - wanted["given"]), Balance.item_name(wanted["item"]), ask, more]}
		return {"type": "none", "text": ask + more}

	# A village kitchen?
	var kitchen_id := _kitchen_here()
	if kitchen_id != "":
		var k: Dictionary = Game.kitchen(kitchen_id)
		var title: String = Balance.KITCHENS[kitchen_id]["title"]
		var status := "%s. %s" % [title, Game.kitchen_status(kitchen_id)]
		if kitchen_id != "pickler":
			status += "\n[R] change what %s makes" % Balance.KITCHENS[kitchen_id]["name"]
		if not k["ready"].is_empty() and not Game.is_full(actor_id):
			return {"type": "kitchen_take", "kitchen": kitchen_id, "text": "Take %d x %s\n%s" % [
				k["ready"].size(), Balance.item_name(k["ready"].back()), status]}
		var fits := Game.kitchen_room_for(actor_id, kitchen_id)
		if fits > 0:
			return {"type": "kitchen_add", "kitchen": kitchen_id, "text": "Give %d to %s\n%s" % [
				fits, Balance.KITCHENS[kitchen_id]["name"], status]}
		return {"type": "none", "text": status}

	# The cooking pot?
	if _at_pot():
		return _pot_action()

	# 3. The nose hair that dangles beside the mouth?
	if here.distance_to(giant.tickle_spot()) < giant.tickle_radius():
		return {"type": "sneeze", "text": "Tug the nose hair (a sneeze ride up to the garden)"}

	# 4. The mouth?
	var carried := Game.inventory(actor_id).size()
	if here.distance_to(giant.feed_spot()) < giant.feed_radius():
		if carried > 0:
			return {"type": "feed", "text": "Feed the giant (%d)" % carried}
		return {"type": "none", "text": "The mouth. It wants food from the garden on its back."}

	# 5. The tinyfolk stall?
	if here.distance_to(main.stall_position()) < 5.0:
		return {"type": "shop", "text": "Trade with the tinyfolk"}
	return {}


## The id of the village kitchen within reach, or "".
func _kitchen_here() -> String:
	for id in Game.open_kitchens():
		if global_position.distance_to(Game.kitchen_position(id) * giant.size) < Balance.KITCHEN_REACH:
			return id
	return ""


func _at_board() -> bool:
	return Game.village_size() > 0 and main.village != null \
		and global_position.distance_to(main.village.board_position()) < Balance.VILLAGE_REACH


func _at_hopper() -> bool:
	return Game.has_upgrade("vine_chute") and main.chute != null \
		and global_position.distance_to(main.chute.hopper_position()) < Balance.CHUTE_REACH


## The thing a vine belt could be tied to here: a chest, the pot, the chute or the mouth.
func _belt_end_here() -> Dictionary:
	var chest := _nearest_chest()
	if chest >= 0:
		return {"kind": "chest", "index": chest}
	if _at_pot():
		return {"kind": "pot", "index": 0}
	if _kitchen_here() != "":
		return {"kind": "kitchen", "index": Balance.KITCHEN_ORDER.find(_kitchen_here())}
	if _at_hopper():
		return {"kind": "chute", "index": 0}
	if global_position.distance_to(giant.feed_spot()) < giant.feed_radius():
		return {"kind": "mouth", "index": 0}
	return {}


## The V key: start a belt, finish it, or roll one back up.
func _press_belt() -> void:
	var here := _belt_end_here()
	if belt_start.get("kind", "") == "chest" and belt_start["index"] >= Game.chests.size():
		belt_start = {}
	if not belt_start.is_empty():
		if here.is_empty():
			Game.toast.emit("Walk up to the cooking pot, the mouth, a chest or the chute, then press V.")
		elif Game.same_end(here, belt_start):
			belt_start = {}
			Game.toast.emit("Belt put away.")
		elif Game.request_add_belt(actor_id, belt_start, here):
			belt_start = {}
		return
	if here.is_empty():
		Game.toast.emit("A vine belt starts at a chest or the cooking pot. Stand by one and press V.")
		return
	var existing := Game.belt_from(here)
	if existing >= 0:
		Game.request_remove_belt(actor_id, existing)
	elif not here["kind"] in ["chest", "pot", "kitchen"]:
		Game.toast.emit("A vine belt starts at a chest or the cooking pot, and can end here.")
	elif Game.belts_in_pocket() <= 0:
		Game.toast.emit("You have no vine belts left. The stall sells them.")
	else:
		belt_start = here
		Sfx.play("click")
		Game.toast.emit("Belt started at %s. Walk to where it should go and press V." % Game.end_name(here))


## A line for the prompt about what V would do here.
func _belt_hint() -> String:
	var here := _belt_end_here()
	if not belt_start.is_empty():
		if here.is_empty():
			return "Laying a vine belt from %s: walk to where it should go" % Game.end_name(belt_start)
		if Game.same_end(here, belt_start):
			return "[V] put the belt away"
		return "[V] end the belt here"
	if here.is_empty():
		return ""
	if Game.belt_from(here) >= 0:
		return "[V] roll up the belt that starts here"
	if here["kind"] in ["chest", "pot", "kitchen"] and Game.belts_in_pocket() > 0:
		return "[V] start a vine belt here (%d left)" % Game.belts_in_pocket()
	return ""


func _at_pot() -> bool:
	return Game.has_upgrade("cooking_pot") and main.pot != null \
		and global_position.distance_to(main.pot.spot()) < Balance.POT_REACH


## What E does at the cooking pot. R stirs and Q takes raw plants back out.
func _pot_action() -> Dictionary:
	if not Game.pot_ready.is_empty():
		if Game.is_full(actor_id):
			return {"type": "none", "text": "Hands full! Feed the giant, then come back for the dishes."}
		return {"type": "pot_take", "text": "Take %d x %s" % [Game.pot_ready.size(), Balance.item_name(Game.pot_ready.back())]}
	if not Game.pot_cooking.is_empty():
		return {"type": "none", "text": "%s is bubbling... %d s" % [
			Balance.item_name(Game.pot_cooking["dish"]), int(ceil(Game.pot_cooking["time_left"]))]}
	var kinds := Game.pot_kinds()
	var extra := ""
	if kinds.size() >= 2:
		var dish := Game.recipe_for(kinds)
		if Game.known_dishes.has(dish):
			extra = "\n[R] Stir: makes %d x %s" % [Game.pot_portions(), Balance.item_name(dish)]
		elif Game.tried_mixes.has(Game.mix_key(kinds)):
			extra = "\nThis mix is mush.  [Q] take it back out"
		else:
			extra = "\n[R] Stir: a mix you have not tried!"
		if dish != "" and dish == Game.craving:
			extra += "\nThe giant is dreaming of this!"
	elif kinds.size() == 1:
		extra = "\nIt needs a second kind of plant.  [Q] take it back out"
	var fits := Game.pot_room_for(actor_id)
	if fits > 0:
		return {"type": "pot_add", "text": "Drop %d in the pot" % fits + extra}
	if kinds.size() >= 2 and not Game.tried_mixes.has(Game.mix_key(kinds)):
		return {"type": "pot_stir", "text": "Stir the pot" + extra.replace("\n[R] Stir:", ":")}
	if kinds.is_empty():
		var order := ""
		if Game.has_upgrade("cook"):
			order = "\nThe cook's order: %s" % (Balance.item_name(Game.cook_order()) if Game.cook_order() != "" else "none yet")
		return {"type": "none", "text": "The cooking pot. Drop in two or three different plants, then stir.%s\n[B] recipe book" % order}
	return {"type": "none", "text": "The pot is waiting." + extra}


## True while a sneeze has hold of you (the wind-up and the flight).
func is_flying() -> bool:
	return not _flight.is_empty()


## Sends the player through the air in a big arc to `target`, after a short wait.
func launch(target: Vector3, arc_height: float, wait: float, seconds: float) -> void:
	_flight = {"from": global_position, "to": target, "height": arc_height,
		"wait": wait, "seconds": seconds, "time": 0.0}
	velocity = Vector3.ZERO


func _fly(delta: float) -> void:
	if _flight["wait"] > 0.0:
		# Ah... ah... hold on to the hair and wobble.
		_flight["wait"] -= delta
		_visual.rotation.z = 0.2 * sin(_time * 30.0)
		return
	_flight["time"] += delta
	var along: float = clampf(_flight["time"] / _flight["seconds"], 0.0, 1.0)
	var spot: Vector3 = _flight["from"].lerp(_flight["to"], along)
	spot.y += _flight["height"] * 4.0 * along * (1.0 - along)
	global_position = spot
	_visual.rotation.z = 0.0
	_visual.rotation.x = -along * TAU * 3.0   # tumbling head over heels
	if along >= 1.0:
		_flight = {}
		_visual.rotation.x = 0.0
		velocity = Vector3.ZERO
		Sfx.play("plant", 0.0, 0.1)
		_land(22.0)


## Bounces the player into the air, for when the giant jolts under their feet.
func hop(speed: float) -> void:
	if is_on_floor() and not frozen and not is_flying():
		velocity.y = speed


func carried_count() -> int:
	return Game.inventory(actor_id).size()


## The chest within reach, or -1 if there is none.
func _nearest_chest() -> int:
	var best := -1
	var best_distance := REACH
	for i in Game.chests.size():
		var distance := global_position.distance_to(Game.chest_position(i, giant.size))
		if distance < best_distance:
			best = i
			best_distance = distance
	return best


## The Q key: pick up an empty chest you are standing at, or put one down.
func _place_or_pick_up_chest() -> void:
	var chest := _nearest_chest()
	if chest >= 0:
		Game.request_pickup_chest(actor_id, chest)
	elif Game.chests_in_pocket() <= 0:
		Game.toast.emit("You have no chest to place. The stall sells them.")
	elif not is_on_floor():
		Game.toast.emit("Stand still on the ground to place a chest.")
	else:
		# Put it one step in front of where the gardener is facing.
		var forward := Vector3(0.0, 0.0, -1.2).rotated(Vector3.UP, _visual.rotation.y)
		var spot := global_position + forward
		spot.y = global_position.y
		Game.request_place_chest(actor_id, spot, giant.size)


## Waves the arms for an action (the legs carry on with whatever they were doing).
func play_action(animation_name: String) -> void:
	if _anim.get("parameters/action/active"):
		return    # still busy with the last one
	_action_anim.animation = animation_name
	_anim.set("parameters/action/request", AnimationNodeOneShot.ONE_SHOT_REQUEST_FIRE)


## A whole-body cheer, for big moments.
func cheer() -> void:
	_anim.set("parameters/cheer/request", AnimationNodeOneShot.ONE_SHOT_REQUEST_FIRE)


func _do_action() -> void:
	var kind: String = _action.get("type", "none")
	if ACTION_ANIMATIONS.has(kind):
		play_action(ACTION_ANIMATIONS[kind])
	if _action.has("tile"):
		# Turn to face the patch, and kick up a little something.
		_face_spot = garden.tile_position(_action["tile"])
		_face_time = 0.6
	match kind:
		"plant":
			if Game.request_plant(actor_id, _action["tile"], selected_seed):
				Effects.burst(main, _face_spot + Vector3(0.0, 0.2, 0.0), Effects.SOIL, 9, 2.6, 0.15)
		"harvest":
			if Game.request_harvest(actor_id, _action["tile"]):
				Effects.burst(main, _face_spot + Vector3(0.0, 0.5, 0.0), Effects.LEAF, 10, 3.0, 0.15)
		"water":
			if Game.request_water(actor_id, _action["tile"]):
				Effects.burst(main, _face_spot + Vector3(0.0, 0.6, 0.0), Effects.WATER, 12, 2.6, 0.1, 0.7)
		"feed":
			Game.request_feed(actor_id)
		"store":
			Game.request_store(actor_id, _action["chest"])
		"take":
			Game.request_take(actor_id, _action["chest"])
		"sneeze":
			Game.request_sneeze(actor_id)
		"chute":
			Game.request_chute(actor_id)
		"bird":
			Game.request_set_bird_crop(actor_id, _action["region"])
		"kitchen_add":
			Game.request_kitchen_add(actor_id, _action["kitchen"])
		"kitchen_take":
			Game.request_kitchen_take(actor_id, _action["kitchen"])
		"village_give":
			Game.request_village_give(actor_id)
		"pot_add":
			Game.request_pot_add(actor_id)
		"pot_stir":
			Game.request_pot_stir(actor_id)
		"pot_take":
			Game.request_pot_take(actor_id)
		"shop":
			main.open_shop()


# -------------------------------------------------------------------- looks --

func _build_body() -> void:
	var shape := CapsuleShape3D.new()
	shape.radius = 0.35
	shape.height = 1.5
	var collision := CollisionShape3D.new()
	collision.shape = shape
	collision.position.y = 0.75
	add_child(collision)

	_visual = Node3D.new()
	add_child(_visual)
	# The gardener is a real, animated model wearing our own straw hat.
	_model = Characters.make("gardener", HEIGHT)
	_visual.add_child(_model)
	Characters.add_straw_hat(_model)
	_build_animations()
	# Whatever you carry is stacked on top of the hat.
	_stack = Node3D.new()
	_stack.position.y = HEIGHT + 0.3
	_visual.add_child(_stack)


## Sets up how the model's animations mix. Standing, walking and running blend by
## speed. Being in the air fades in a jump pose. On top of that, an "action" can
## take over the arms and chest only, so you can plant and pick while you walk.
func _build_animations() -> void:
	var tree := AnimationNodeBlendTree.new()

	var move := AnimationNodeBlendSpace1D.new()
	move.min_space = 0.0
	move.max_space = 2.0
	move.sync = true
	for entry in [["Idle", 0.0], ["Walking_A", 1.0], ["Running_A", 2.0]]:
		var step := AnimationNodeAnimation.new()
		step.animation = entry[0]
		move.add_blend_point(step, entry[1], -1, entry[0])
	tree.add_node("move", move)
	tree.add_node("speed", AnimationNodeTimeScale.new())
	tree.connect_node("speed", 0, "move")

	var air := AnimationNodeAnimation.new()
	air.animation = "Jump_Idle"
	tree.add_node("air", air)
	tree.add_node("in_air", AnimationNodeBlend2.new())
	tree.connect_node("in_air", 0, "speed")
	tree.connect_node("in_air", 1, "air")

	# Actions are played at double speed (they are long) on the upper body only.
	_action_anim = AnimationNodeAnimation.new()
	_action_anim.animation = "Interact"
	tree.add_node("action_anim", _action_anim)
	tree.add_node("action_speed", AnimationNodeTimeScale.new())
	tree.connect_node("action_speed", 0, "action_anim")
	var action := AnimationNodeOneShot.new()
	action.fadein_time = 0.08
	action.fadeout_time = 0.2
	action.filter_enabled = true
	for bone in Characters.UPPER_BODY:
		action.set_filter_path(NodePath("Rig/Skeleton3D:" + bone), true)
	tree.add_node("action", action)
	tree.connect_node("action", 0, "in_air")
	tree.connect_node("action", 1, "action_speed")

	var cheer_anim := AnimationNodeAnimation.new()
	cheer_anim.animation = "Cheer"
	tree.add_node("cheer_anim", cheer_anim)
	var cheer_shot := AnimationNodeOneShot.new()
	cheer_shot.fadein_time = 0.15
	cheer_shot.fadeout_time = 0.3
	tree.add_node("cheer", cheer_shot)
	tree.connect_node("cheer", 0, "action")
	tree.connect_node("cheer", 1, "cheer_anim")
	tree.connect_node("output", 0, "cheer")

	_anim = AnimationTree.new()
	_anim.tree_root = tree
	_model.get_node("Model").add_child(_anim)
	_anim.anim_player = _anim.get_path_to(Characters.animation_player(_model))
	_anim.active = true
	_anim.set("parameters/action_speed/scale", 2.0)


func _build_camera() -> void:
	# The camera is not glued to the gardener. It follows on its own every frame
	# (see _follow_camera), which is why it is "top level".
	_camera_yaw = Node3D.new()
	_camera_yaw.top_level = true
	_camera_yaw.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(_camera_yaw)
	_spring = SpringArm3D.new()
	_spring.spring_length = _zoom
	_spring.margin = 0.4
	_spring.rotation.x = deg_to_rad(-22.0)
	_spring.add_excluded_object(get_rid())
	_camera_yaw.add_child(_spring)
	camera = Camera3D.new()
	camera.fov = CAMERA_FOV
	camera.far = 1500.0
	_spring.add_child(camera)
	camera.make_current()


## Points the camera the same way as the given direction (used at the start).
func face_camera(direction: Vector3) -> void:
	_camera_yaw.rotation.y = atan2(-direction.x, -direction.z)
	_visual.rotation.y = _camera_yaw.rotation.y


func _refresh_stack() -> void:
	var carried := Game.inventory(actor_id)
	if carried == _stack_shown:
		return
	var had := _stack_shown.size()
	_stack_shown = carried.duplicate()
	for child in _stack.get_children():
		child.free()
	for i in carried.size():
		var item := PlantVisuals.make_item(carried[i])
		item.position.y = i * 0.3
		item.rotation.y = i * 1.1
		_stack.add_child(item)
		if i >= had:
			# Something new on the pile: it pops into place.
			item.scale = Vector3.ONE * 0.2
			var pop := item.create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
			pop.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			pop.tween_property(item, "scale", Vector3.ONE, 0.25)
