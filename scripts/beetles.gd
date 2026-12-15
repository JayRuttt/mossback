extends Node3D
## The beetle helpers. Each beetle picks ripe plants, replants them, then carries
## the harvest down an arm to the mouth. They use the very same Game.request_...()
## functions as the player, each with its own actor id.

const SPEED := 6.0

var giant: Node3D
var garden: Node3D

var _beetles: Array = []   # One Dictionary per beetle.
var _time := 0.0


func _process(delta: float) -> void:
	_time += delta
	while _beetles.size() < Game.upgrade_count("beetle"):
		_spawn()
	for beetle in _beetles:
		_think(beetle, delta)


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
	var start: Vector3 = GiantShape.on_surface(Vector3(-3.0 + index * 1.5, 0.0, 1.0), giant.size)
	node.position = start
	_beetles.append({
		"id": Game.FIRST_BEETLE_ID + index,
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
	match beetle["state"]:
		"idle":
			beetle["wait"] -= delta
			if Game.is_full(id):
				_start_delivery(beetle)
			elif beetle["wait"] <= 0.0:
				var tile := _find_ripe_tile(beetle)
				if tile >= 0:
					beetle["tile"] = tile
					beetle["state"] = "to_tile"
				elif Game.inventory(id).size() > 0:
					_start_delivery(beetle)   # Nothing else is ripe: deliver what we have.
				else:
					beetle["wait"] = 0.5
		"to_tile":
			var spot: Vector3 = garden.tile_position(beetle["tile"])
			if _walk_toward(beetle, spot, delta):
				var tile: Dictionary = Game.tiles[beetle["tile"]]
				var plant_id: String = tile["plant"]
				if Game.request_harvest(id, beetle["tile"]):
					Game.request_plant(id, beetle["tile"], plant_id)
				beetle["tile"] = -1
				beetle["state"] = "idle"
				beetle["wait"] = 0.3
		"deliver", "return":
			if beetle["route"].is_empty():
				if beetle["state"] == "deliver":
					Game.request_feed(id)
					_plan_route(beetle, true)
					beetle["state"] = "return"
				else:
					beetle["state"] = "idle"
			elif _walk_toward(beetle, beetle["route"][0], delta):
				beetle["route"].pop_front()
	_show_stack(beetle)


func _find_ripe_tile(beetle: Dictionary) -> int:
	var claimed := {}
	for other in _beetles:
		if other != beetle and other["tile"] >= 0:
			claimed[other["tile"]] = true
	var best := -1
	var best_distance := INF
	# Beetles only work the giant's back for now. The Beard Forest is yours.
	for i in Game.unlocked_tile_count():
		var tile: Dictionary = Game.tiles[i]
		if tile["plant"] == "" or tile["progress"] < 1.0 or claimed.has(i):
			continue
		var distance: float = beetle["node"].position.distance_to(garden.tile_position(i))
		if distance < best_distance:
			best = i
			best_distance = distance
	return best


func _start_delivery(beetle: Dictionary) -> void:
	_plan_route(beetle, false)
	beetle["state"] = "deliver"


## The walk from the back, over a shoulder, down an arm, to the mouth (or back again).
func _plan_route(beetle: Dictionary, going_home: bool) -> void:
	var side: float = beetle["side"]
	var s: float = giant.size
	var route := [
		Vector3(9.0 * side, 0.0, -10.0) * s,
		Vector3(11.0 * side, 0.0, -16.0) * s,
		Vector3(17.0 * side, 0.0, -30.0) * s,
		Vector3(9.5 * side, 0.0, -44.0) * s,
		Vector3(2.5 * side, 0.0, -43.0) * s,
	]
	if going_home:
		route.reverse()
		route.pop_front()
		route.append(Vector3(4.0 * side, 0.0, 0.0) * s)
	beetle["route"] = route


## Walks toward a spot, sticking to the giant's surface. Returns true on arrival.
func _walk_toward(beetle: Dictionary, target: Vector3, delta: float) -> bool:
	var node: Node3D = beetle["node"]
	var offset := Vector2(target.x - node.position.x, target.z - node.position.z)
	var step := SPEED * delta
	var arrived := offset.length() <= maxf(step, 0.6)
	if not arrived:
		var move := offset.normalized() * step
		node.position.x += move.x
		node.position.z += move.y
		node.rotation.y = lerp_angle(node.rotation.y, atan2(-move.x, -move.y), minf(1.0, delta * 10.0))
	var ground: float = giant.surface_height(node.position.x, node.position.z)
	node.position.y = ground + absf(sin(_time * 12.0 + beetle["id"])) * 0.08
	return arrived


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
