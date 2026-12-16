extends Node3D
## The beetle helpers. Each beetle has a job you choose (walk up and press R):
##   Picker  - picks ripe plants and replants them. Drops the harvest in a chest on
##             the giant's back if there is one, otherwise walks it to the mouth.
##   Hauler  - carries food from chests to the mouth and feeds the giant.
##   Waterer - waters growing plants whose soil is dry.
## Beetles with nothing to do walk home to the nest, where a board lists the crew.
## They use the very same Game.request_...() functions as the player, each with its
## own actor id.

const FRONT_LINE := -34.0   # past this z (for a size-1 giant) is the ground by the face

var giant: Node3D
var garden: Node3D
var chute: Node3D            # set by main.gd; used once the vine chute is bought

var _beetles: Array = []   # One Dictionary per beetle.
var _time := 0.0
var _nest: Node3D
var _board: Label3D
var _board_text := ""


func _process(delta: float) -> void:
	_time += delta
	while _beetles.size() < Game.upgrade_count("beetle"):
		_spawn()
	for beetle in _beetles:
		_think(beetle, delta)
	_update_nest()


## Where the beetle with this actor id is right now (for the food-throwing effect).
func position_of(actor_id: int) -> Vector3:
	for beetle in _beetles:
		if beetle["id"] == actor_id:
			return beetle["node"].position
	return Vector3.ZERO


## Called when the giant grows, so nobody ends up inside the rock.
func rescale(ratio: float) -> void:
	for beetle in _beetles:
		beetle["node"].position *= ratio
		for i in beetle["route"].size():
			beetle["route"][i] *= ratio


func _spawn() -> void:
	var index := _beetles.size()
	var node := Node3D.new()
	add_child(node)
	var shell: Color = [Color(0.42, 0.25, 0.55), Color(0.2, 0.45, 0.5), Color(0.6, 0.3, 0.25)][index % 3]
	Build.sphere(node, 0.5, shell, Vector3(0.0, 0.38, 0.1), Vector3(1.0, 0.7, 1.25))
	Build.sphere(node, 0.24, Color(0.18, 0.15, 0.2), Vector3(0.0, 0.32, -0.6))
	Build.sphere(node, 0.06, Color.WHITE, Vector3(-0.1, 0.4, -0.8), Vector3.ONE, 0.0, 6)
	Build.sphere(node, 0.06, Color.WHITE, Vector3(0.1, 0.4, -0.8), Vector3.ONE, 0.0, 6)
	# The tiny hat. Very important.
	Build.cylinder(node, 0.2, 0.2, 0.03, Color(0.12, 0.12, 0.14), Vector3(0.0, 0.56, -0.6))
	Build.cylinder(node, 0.12, 0.13, 0.2, Color(0.12, 0.12, 0.14), Vector3(0.0, 0.66, -0.6))
	Build.cylinder(node, 0.135, 0.135, 0.05, Color(0.8, 0.3, 0.3), Vector3(0.0, 0.6, -0.6))
	var stack := Node3D.new()
	stack.position = Vector3(0.0, 0.85, 0.15)
	node.add_child(stack)
	var start: Vector3 = GiantShape.on_surface(GiantShape.NEST_SPOT + Vector3(cos(TAU * index / 6.0), 0.0, sin(TAU * index / 6.0)) * 2.3, giant.size)
	node.position = start
	_beetles.append({
		"id": Game.FIRST_BEETLE_ID + index,
		"index": index,
		"label": Build.label(node, "", Vector3(0.0, 1.4 + 0.35 * (index % 3), 0.0), 30, Color(1.0, 0.97, 0.88)),
		"label_text": "",
		"goal": "",
		"goal_index": -1,
		"node": node,
		"stack": stack,
		"stack_shown": 0,
		"state": "idle",
		"tile": -1,
		"route": [],
		"side": -1.0 if index % 2 == 0 else 1.0,
		"wait": 0.0,
	})


func _think(beetle: Dictionary, delta: float) -> void:
	var id: int = beetle["id"]
	var job: String = Game.beetle_job(beetle["index"])
	var carrying := Game.inventory(id).size()
	match beetle["state"]:
		"idle":
			beetle["wait"] -= delta
			if beetle["wait"] > 0.0:
				pass
			elif job == "haul":
				if carrying > 0:
					_deliver(beetle)
				else:
					var chest := _fullest_chest()
					if chest >= 0:
						_go(beetle, "take", chest, Game.chest_position(chest, giant.size))
					else:
						_rest(beetle)
			elif job == "water":
				if carrying > 0:
					_unload(beetle)   # still holding food from an earlier job
				else:
					var dry := _find_tile(beetle, true)
					if dry >= 0:
						beetle["tile"] = dry
						_go(beetle, "water", dry, garden.tile_position(dry))
					else:
						_rest(beetle)
			else:   # "pick"
				var ripe := -1 if Game.is_full(id) else _find_tile(beetle, false)
				if ripe >= 0:
					beetle["tile"] = ripe
					_go(beetle, "pick", ripe, garden.tile_position(ripe))
				elif carrying > 0:
					_unload(beetle)
				else:
					_rest(beetle)
		"walk":
			if beetle["goal"] == "rest":
				# Only strolling home: stop and look for work again every so often.
				beetle["wait"] -= delta
				if beetle["wait"] <= 0.0:
					beetle["state"] = "idle"
			if beetle["state"] != "walk":
				pass
			elif beetle["route"].is_empty():
				_arrive(beetle)
			elif _walk_toward(beetle, beetle["route"][0], delta):
				beetle["route"].pop_front()
	_show_stack(beetle)
	_show_label(beetle)


## Sets the beetle walking to a spot, and remembers what to do when it gets there.
func _go(beetle: Dictionary, goal: String, index: int, target: Vector3) -> void:
	beetle["goal"] = goal
	beetle["goal_index"] = index
	beetle["route"] = _route_to(beetle, target)
	beetle["state"] = "walk"


## Nothing to do: wander home to the nest and wait there.
func _rest(beetle: Dictionary) -> void:
	var home := _rest_spot(beetle)
	var here: Vector3 = beetle["node"].position
	if Vector2(here.x - home.x, here.z - home.z).length() > 1.2:
		_go(beetle, "rest", -1, home)
	beetle["wait"] = 0.7


## Each beetle has its own place in a ring around the nest.
func _rest_spot(beetle: Dictionary) -> Vector3:
	var angle: float = TAU * beetle["index"] / 6.0
	var spot := GiantShape.NEST_SPOT + Vector3(cos(angle), 0.0, sin(angle)) * 2.3
	return GiantShape.on_surface(spot, giant.size)


func _speed() -> float:
	return Balance.BEETLE_SPEED * (1.0 + Balance.BEETLE_SPEED_PER_BOOTS * Game.upgrade_count("beetle_boots"))


## The nest appears with your first beetle. Its board lists who does what.
func _update_nest() -> void:
	if _beetles.is_empty():
		return
	if _nest == null:
		_nest = Node3D.new()
		add_child(_nest)
		var mud := Color(0.45, 0.33, 0.24)
		Build.sphere(_nest, 1.3, mud, Vector3(0.0, 0.25, 0.0), Vector3(1.0, 0.75, 1.0), 0.0, 12)
		Build.sphere(_nest, 0.8, mud.lightened(0.08), Vector3(0.7, 0.2, 0.5), Vector3(1.0, 0.7, 1.0), 0.0, 10)
		Build.sphere(_nest, 0.7, mud.darkened(0.08), Vector3(-0.8, 0.2, -0.3), Vector3(1.0, 0.7, 1.0), 0.0, 10)
		Build.sphere(_nest, 0.5, Color(0.12, 0.08, 0.08), Vector3(0.0, 0.45, -1.05), Vector3(1.0, 1.0, 0.5), 0.0, 10)
		for k in 5:
			var twig := Build.cylinder(_nest, 0.04, 0.05, 1.1, Color(0.36, 0.26, 0.17),
				Vector3(cos(k * 1.3) * 0.7, 1.1, sin(k * 1.3) * 0.7))
			twig.rotation_degrees = Vector3(18.0 * cos(k * 2.0), 0.0, 18.0 * sin(k * 2.0))
		_board = Build.label(_nest, "", Vector3(0.0, 3.4, 0.0), 44, Color(1.0, 0.97, 0.88))
	_nest.position = GiantShape.on_surface(GiantShape.NEST_SPOT, giant.size)
	var lines := ["THE BEETLE NEST"]
	for beetle in _beetles:
		var index: int = beetle["index"]
		lines.append("%s: %s  %d/%d" % [Balance.BEETLE_NAMES[index % Balance.BEETLE_NAMES.size()],
			Balance.BEETLE_JOBS[Game.beetle_job(index)]["name"],
			Game.inventory(beetle["id"]).size(), Game.capacity(beetle["id"])])
	var text := "\n".join(lines)
	if text != _board_text:
		_board_text = text
		_board.text = text


## A picker with full arms: drop it in a chest on the giant's back if one has room,
## otherwise make the long walk to the mouth.
func _unload(beetle: Dictionary) -> void:
	var chest := _nearest_chest_with_room(beetle)
	if chest >= 0:
		_go(beetle, "store", chest, Game.chest_position(chest, giant.size))
	else:
		_deliver(beetle)


## Take food to the giant: down the vine chute if you own one and the beetle is on
## the back, otherwise on foot to the mouth.
func _deliver(beetle: Dictionary) -> void:
	if Game.has_upgrade("vine_chute") and chute and _on_back(beetle["node"].position):
		_go(beetle, "chute", -1, chute.hopper_position() + Vector3(1.3 * beetle["side"], 0.0, 1.0))
	else:
		_go(beetle, "mouth", -1, _mouth_spot(beetle))


func _arrive(beetle: Dictionary) -> void:
	var id: int = beetle["id"]
	var index: int = beetle["goal_index"]
	match beetle["goal"]:
		"pick":
			var plant_id: String = Game.tiles[index]["plant"]
			if Game.request_harvest(id, index):
				Game.request_plant(id, index, plant_id)
		"water":
			Game.request_water(id, index)
		"store":
			Game.request_store(id, index)
			if Game.inventory(id).size() > 0:
				# The chest filled up (or was moved). Take the rest to the mouth.
				beetle["tile"] = -1
				_deliver(beetle)
				return
		"take":
			Game.request_take(id, index)
		"mouth":
			Game.request_feed(id)
		"chute":
			Game.request_chute(id)
		"rest":
			beetle["state"] = "idle"
			beetle["wait"] = 0.7
			return
	beetle["tile"] = -1
	beetle["state"] = "idle"
	beetle["wait"] = 0.3


## Finds the nearest patch that needs this beetle: a ripe one to pick, or (for
## waterers) a growing one with dry soil. Patches another beetle is heading for
## are skipped. Beetles only work the giant's back; the Beard Forest is yours.
func _find_tile(beetle: Dictionary, for_water: bool) -> int:
	if for_water and Game.has_upgrade("sprinkler"):
		return -1   # the sprinklers already do this
	var claimed := {}
	for other in _beetles:
		if other != beetle and other["tile"] >= 0:
			claimed[other["tile"]] = true
	var best := -1
	var best_distance := INF
	for i in Game.unlocked_tile_count():
		var tile: Dictionary = Game.tiles[i]
		if claimed.has(i) or tile["plant"] == "":
			continue
		if for_water:
			if tile["progress"] >= 1.0 or tile["water"] > Balance.BEETLE_WATER_BELOW:
				continue
		elif tile["progress"] < 1.0:
			continue
		var distance: float = beetle["node"].position.distance_to(garden.tile_position(i))
		if distance < best_distance:
			best = i
			best_distance = distance
	return best


func _on_back(spot: Vector3) -> bool:
	return spot.z > FRONT_LINE * giant.size


func _nearest_chest_with_room(beetle: Dictionary) -> int:
	var best := -1
	var best_distance := INF
	for i in Game.chests.size():
		var spot := Game.chest_position(i, giant.size)
		if not _on_back(spot) or Game.chests[i]["items"].size() >= Balance.CHEST_CAPACITY:
			continue
		var distance: float = beetle["node"].position.distance_to(spot)
		if distance < best_distance:
			best = i
			best_distance = distance
	return best


func _fullest_chest() -> int:
	var best := -1
	var most := 0
	for i in Game.chests.size():
		var held: int = Game.chests[i]["items"].size()
		if held > most:
			best = i
			most = held
	return best


func _mouth_spot(beetle: Dictionary) -> Vector3:
	return Vector3(2.5 * beetle["side"], 0.0, -43.0) * giant.size


## The way from where the beetle is to a spot. Between the back and the ground in
## front of the face it goes over a shoulder and along an arm.
func _route_to(beetle: Dictionary, target: Vector3) -> Array:
	var side: float = beetle["side"]
	var s: float = giant.size
	var from_back := _on_back(beetle["node"].position)
	var to_back := _on_back(target)
	if from_back == to_back:
		return [target]
	var arm := [
		Vector3(9.0 * side, 0.0, -10.0) * s,
		Vector3(11.0 * side, 0.0, -16.0) * s,
		Vector3(17.0 * side, 0.0, -30.0) * s,
		Vector3(9.5 * side, 0.0, -44.0) * s,
	]
	if to_back:
		arm.reverse()
	arm.append(target)
	return arm


## Walks toward a spot, sticking to the giant's surface. Returns true on arrival.
func _walk_toward(beetle: Dictionary, target: Vector3, delta: float) -> bool:
	var node: Node3D = beetle["node"]
	var offset := Vector2(target.x - node.position.x, target.z - node.position.z)
	var step := _speed() * delta
	var arrived := offset.length() <= maxf(step, 0.6)
	if not arrived:
		var move := offset.normalized() * step
		node.position.x += move.x
		node.position.z += move.y
		node.rotation.y = lerp_angle(node.rotation.y, atan2(-move.x, -move.y), minf(1.0, delta * 10.0))
	var ground: float = giant.surface_height(node.position.x, node.position.z)
	node.position.y = ground + absf(sin(_time * 12.0 + beetle["id"])) * 0.08
	return arrived


## The nearest beetle within `reach` of a spot, or -1.
func nearest(spot: Vector3, reach: float) -> int:
	var best := -1
	var best_distance := reach
	for beetle in _beetles:
		var distance: float = beetle["node"].position.distance_to(spot)
		if distance < best_distance:
			best = beetle["index"]
			best_distance = distance
	return best


## Set by the player script: which beetle (if any) is close enough to give orders to.
var listening := -1


func _show_label(beetle: Dictionary) -> void:
	var index: int = beetle["index"]
	var job: Dictionary = Balance.BEETLE_JOBS[Game.beetle_job(index)]
	var text := "%s the %s" % [Balance.BEETLE_NAMES[index % Balance.BEETLE_NAMES.size()], job["name"]]
	var carried := Game.inventory(beetle["id"]).size()
	if carried > 0:
		text += "  (%d/%d)" % [carried, Game.capacity(beetle["id"])]
	if listening == index:
		text += "\n[R] change job"
	if text != beetle["label_text"]:
		beetle["label_text"] = text
		beetle["label"].text = text


func _show_stack(beetle: Dictionary) -> void:
	var carried := Game.inventory(beetle["id"])
	if carried.size() == beetle["stack_shown"]:
		return
	beetle["stack_shown"] = carried.size()
	var stack: Node3D = beetle["stack"]
	for child in stack.get_children():
		child.free()
	for i in carried.size():
		var item := PlantVisuals.make_item(carried[i])
		item.position.y = i * 0.3
		stack.add_child(item)
