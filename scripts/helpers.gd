extends Node3D
## The helpers that come after beetles: garden snails and lantern moths.
## Like beetles, they do everything through Game.request_* with ids of their own.
##
## A snail tends one garden on the ground. It picks ripe plants, replants them, and
## when it is full it fills a chest on the ground nearby or walks to the mouth.
## A moth fetches finished dishes from the pot or a village kitchen and flies them
## to the mouth.

const SHELL := Color(0.8, 0.55, 0.35)
const SNAIL_BODY := Color(0.75, 0.82, 0.6)
const MOTH_BODY := Color(0.9, 0.88, 0.8)
const LANTERN := Color(1.0, 0.85, 0.4)

var giant: Node3D
var pot: Node3D

var _snails: Array = []   # {"id", "index", "node", "label", "stack", "shown", "state", "goal", "tile", "target", "wait"}
var _moths: Array = []    # {"id", "node", "wings", "stack", "shown", "state", "source", "from", "to", "along", "wait"}
var _time := 0.0


func position_of(actor_id: int) -> Vector3:
	for helper in _snails + _moths:
		if helper["id"] == actor_id:
			return helper["node"].position
	return giant.feed_spot()


## Called when the giant grows, so everyone moves out with it.
func rescale(ratio: float) -> void:
	for helper in _snails + _moths:
		helper["node"].position *= ratio
		helper["state"] = "idle"


## The snail within talking distance of a spot, or -1.
func snail_near(spot: Vector3) -> int:
	var best := -1
	var best_distance: float = Balance.SNAIL_TALK_REACH
	for snail in _snails:
		var distance: float = snail["node"].position.distance_to(spot)
		if distance < best_distance:
			best = snail["index"]
			best_distance = distance
	return best


func _process(delta: float) -> void:
	_time += delta
	while _snails.size() < Game.upgrade_count("snail"):
		_add_snail()
	while _moths.size() < Game.upgrade_count("moth"):
		_add_moth()
	for snail in _snails:
		_run_snail(snail, delta)
	for moth in _moths:
		_run_moth(moth, delta)


# ------------------------------------------------------------------- snails --

func _add_snail() -> void:
	var index := _snails.size()
	var node := Node3D.new()
	add_child(node)
	Build.sphere(node, 0.5, SNAIL_BODY, Vector3(0.0, 0.3, 0.2), Vector3(0.7, 0.55, 1.7), 0.0, 10)
	Build.sphere(node, 0.6, SHELL, Vector3(0.0, 0.85, -0.15), Vector3(0.7, 1.0, 1.0), 0.0, 12)
	Build.sphere(node, 0.32, SHELL.darkened(0.2), Vector3(0.0, 0.85, -0.15), Vector3(0.75, 1.0, 1.0), 0.0, 8)
	for side in [-1.0, 1.0]:
		Build.cylinder(node, 0.04, 0.04, 0.5, SNAIL_BODY, Vector3(0.14 * side, 0.7, 0.95))
		Build.sphere(node, 0.08, Color(0.15, 0.15, 0.15), Vector3(0.14 * side, 0.98, 0.95), Vector3.ONE, 0.0, 6)
	var stack := Node3D.new()
	stack.position = Vector3(0.0, 1.5, -0.15)
	node.add_child(stack)
	var label := Build.label(node, "", Vector3(0.0, 2.6, 0.0), 34, Color(1.0, 0.95, 0.8))
	var home := _snail_home(Game.snail_region(index)) + Vector3(index * 1.5, 0.0, 0.0)
	node.position = home
	_snails.append({"id": Game.FIRST_SNAIL_ID + index, "index": index, "node": node, "label": label,
		"stack": stack, "shown": -1, "state": "idle", "goal": "", "tile": -1, "target": home, "wait": 1.0})


## Where a snail waits when its garden has nothing to pick.
func _snail_home(region: String) -> Vector3:
	var spot: Vector3 = GiantShape.STALL_SPOT + Vector3(-4.0, 0.0, 3.0)
	if region == "beard":
		spot = GiantShape.BEARD_CENTER + Vector3(0.0, 0.0, 6.5)
	elif region == "belly":
		spot = GiantShape.BELLY_CENTER + Vector3(0.0, 0.0, 9.5)
	return _on_ground(spot * giant.size)


func _on_ground(spot: Vector3) -> Vector3:
	return Vector3(spot.x, maxf(0.0, GiantShape.height(spot.x, spot.z, giant.size)), spot.z)


func _run_snail(snail: Dictionary, delta: float) -> void:
	var id: int = snail["id"]
	var region: String = Game.snail_region(snail["index"])
	var carried := Game.inventory(id)
	if snail["state"] == "idle":
		snail["wait"] -= delta
		if snail["wait"] <= 0.0:
			snail["wait"] = 0.6
			var ripe := -1 if Game.is_full(id) or region == "" else _ripe_tile(snail, region)
			if ripe >= 0:
				snail["tile"] = ripe
				_snail_go(snail, "pick", GiantShape.tile_position(ripe, giant.size))
			elif not carried.is_empty():
				var chest := _ground_chest(snail)
				if chest >= 0:
					snail["tile"] = chest
					_snail_go(snail, "store", Game.chest_position(chest, giant.size) + Vector3(1.2, 0.0, 0.0))
				else:
					_snail_go(snail, "mouth", giant.feed_spot() + Vector3(-3.0 - snail["index"] * 1.5, 0.0, -2.0))
			elif snail["node"].position.distance_to(_snail_home(region)) > 2.5:
				_snail_go(snail, "rest", _snail_home(region) + Vector3(snail["index"] * 1.5, 0.0, 0.0))
	else:
		var node: Node3D = snail["node"]
		var target: Vector3 = snail["target"]
		var flat := Vector2(target.x - node.position.x, target.z - node.position.z)
		var step := Balance.SNAIL_SPEED * delta
		if flat.length() <= step + 0.2:
			_snail_arrive(snail)
		else:
			var move := flat.normalized() * step
			node.position = _on_ground(node.position + Vector3(move.x, 0.0, move.y))
			node.rotation.y = lerp_angle(node.rotation.y, atan2(move.x, move.y), minf(1.0, delta * 5.0))
			node.scale.z = 1.0 + 0.08 * sin(_time * 5.0)   # a stretchy snail crawl
	_show_stack(snail)
	var place: String = "resting" if region == "" else Balance.REGIONS[region]["name"]
	snail["label"].text = "%s the Snail: %s (%d/%d)\n[R] move it" % [
		Balance.SNAIL_NAMES[snail["index"] % Balance.SNAIL_NAMES.size()], place, carried.size(), Balance.SNAIL_CARRY]


func _snail_go(snail: Dictionary, goal: String, target: Vector3) -> void:
	snail["state"] = "walk"
	snail["goal"] = goal
	snail["target"] = target


func _snail_arrive(snail: Dictionary) -> void:
	var id: int = snail["id"]
	match snail["goal"]:
		"pick":
			var tile: int = snail["tile"]
			var plant_id: String = Game.tiles[tile]["plant"]
			if Game.request_harvest(id, tile):
				Game.request_plant(id, tile, plant_id)
		"store":
			if snail["tile"] < Game.chests.size():
				Game.request_store(id, snail["tile"])
		"mouth":
			Game.request_feed(id)
	snail["state"] = "idle"
	snail["tile"] = -1
	snail["wait"] = 0.5


## The nearest ripe patch in the snail's garden that no other snail is heading for.
func _ripe_tile(snail: Dictionary, region: String) -> int:
	var claimed := {}
	for other in _snails:
		if other != snail and other["goal"] == "pick" and other["state"] == "walk":
			claimed[other["tile"]] = true
	var best := -1
	var best_distance := INF
	for i in Game.unlocked_tiles():
		if Game.tile_region(i) != region or claimed.has(i):
			continue
		if Game.tiles[i]["plant"] == "" or Game.tiles[i]["progress"] < 1.0:
			continue
		var distance: float = snail["node"].position.distance_to(GiantShape.tile_position(i, giant.size))
		if distance < best_distance:
			best = i
			best_distance = distance
	return best


## The nearest chest with room that stands on the ground within a short crawl.
func _ground_chest(snail: Dictionary) -> int:
	var best := -1
	var best_distance: float = 30.0 * giant.size
	for i in Game.chests.size():
		var spot := Game.chest_position(i, giant.size)
		if spot.y > 1.5 * giant.size or Game.chests[i]["items"].size() >= Game.chest_capacity():
			continue
		var distance: float = snail["node"].position.distance_to(spot)
		if distance < best_distance:
			best = i
			best_distance = distance
	return best


# -------------------------------------------------------------------- moths --

func _add_moth() -> void:
	var index := _moths.size()
	var node := Node3D.new()
	add_child(node)
	Build.sphere(node, 0.28, MOTH_BODY, Vector3.ZERO, Vector3(0.8, 0.8, 1.6), 0.0, 8)
	Build.sphere(node, 0.2, LANTERN, Vector3(0.0, -0.05, -0.45), Vector3.ONE, 1.6, 8)
	var wings: Array = []
	for side in [-1.0, 1.0]:
		var hinge := Node3D.new()
		node.add_child(hinge)
		Build.sphere(hinge, 0.5, MOTH_BODY.darkened(0.12), Vector3(0.5 * side, 0.0, 0.0), Vector3(1.0, 0.06, 0.8), 0.0, 8)
		wings.append(hinge)
	var stack := Node3D.new()
	stack.position = Vector3(0.0, -0.6, 0.0)
	node.add_child(stack)
	node.position = _moth_rest(index)
	_moths.append({"id": Game.FIRST_MOTH_ID + index, "index": index, "node": node, "wings": wings, "stack": stack,
		"shown": -1, "state": "idle", "source": "", "from": node.position, "to": node.position, "along": 1.0, "wait": 1.0})


## Moths hover over the cooking pot when there is nothing to carry.
func _moth_rest(index: int) -> Vector3:
	return GiantShape.pot_position(giant.size) + Vector3(-2.0 + index * 2.0, 6.0, 2.0)


func _source_spot(source: String) -> Vector3:
	if source == "pot":
		return GiantShape.pot_position(giant.size) + Vector3(0.0, 3.2, 0.0)
	return Game.kitchen_position(source) * giant.size + Vector3(0.0, 3.0, 0.0)


func _run_moth(moth: Dictionary, delta: float) -> void:
	var id: int = moth["id"]
	var node: Node3D = moth["node"]
	for i in 2:
		moth["wings"][i].rotation.z = (0.9 if i == 0 else -0.9) * sin(_time * 22.0 + moth["index"])
	if moth["state"] == "idle":
		node.position.y += 0.4 * sin(_time * 2.0 + moth["index"]) * delta
		moth["wait"] -= delta
		if moth["wait"] <= 0.0:
			moth["wait"] = 0.8
			if not Game.inventory(id).is_empty():
				_moth_fly(moth, "deliver", giant.mouth_position() + Vector3(0.0, 1.5, -2.5 * giant.size))
			else:
				var source := _free_source(moth)
				if source != "":
					moth["source"] = source
					_moth_fly(moth, "fetch", _source_spot(source))
				elif node.position.distance_to(_moth_rest(moth["index"])) > 3.0:
					_moth_fly(moth, "rest", _moth_rest(moth["index"]))
	else:
		var from: Vector3 = moth["from"]
		var to: Vector3 = moth["to"]
		var length := maxf(1.0, from.distance_to(to))
		moth["along"] = minf(1.0, moth["along"] + Balance.MOTH_SPEED * delta / length)
		var along: float = moth["along"]
		# Fly in a gentle arc, high enough to clear the giant's arms.
		var spot := from.lerp(to, along)
		spot.y += sin(along * PI) * minf(8.0, length * 0.25)
		node.position = spot
		var heading := Vector2(to.x - from.x, to.z - from.z)
		if heading.length() > 0.1:
			node.rotation.y = atan2(heading.x, heading.y)
		if along >= 1.0:
			match moth["state"]:
				"fetch":
					Game.request_courier_take(id, moth["source"])
				"deliver":
					Game.request_feed(id)
			moth["state"] = "idle"
			moth["wait"] = 0.4
	_show_stack(moth)


func _moth_fly(moth: Dictionary, goal: String, target: Vector3) -> void:
	moth["state"] = goal
	moth["from"] = moth["node"].position
	moth["to"] = target
	moth["along"] = 0.0


## A place with dishes waiting that no other moth is already flying to.
func _free_source(moth: Dictionary) -> String:
	var source := Game.courier_source()
	for other in _moths:
		if other != moth and other["state"] == "fetch" and other["source"] == source:
			return ""
	return source


func _show_stack(helper: Dictionary) -> void:
	var carried := Game.inventory(helper["id"])
	if carried.size() == helper["shown"]:
		return
	helper["shown"] = carried.size()
	var stack: Node3D = helper["stack"]
	for child in stack.get_children():
		child.free()
	for i in mini(carried.size(), 6):
		var item := PlantVisuals.make_item(carried[i])
		item.position.y = i * 0.3
		stack.add_child(item)
