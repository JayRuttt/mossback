extends Node3D
## The seed birds. Each region has a perch with one bird. Stand at a perch and press
## E to choose which crop that bird sows. It then flies to every empty patch in its
## region and plants it, using the same Game.request_plant() as the player.

const FLY_SPEED := 14.0

var giant: Node3D
var garden: Node3D

var _birds := {}    # region id -> Dictionary of nodes and what the bird is doing
var _time := 0.0


func _process(delta: float) -> void:
	_time += delta
	if not Game.has_upgrade("seed_bird"):
		return
	for region in Balance.REGION_ORDER:
		if not Game.is_region_open(region):
			continue
		if not _birds.has(region):
			_make(region)
		_think(_birds[region], delta)


## Where the perch for a region stands right now.
func perch_position(region: String) -> Vector3:
	return GiantShape.on_surface(GiantShape.PERCH_SPOTS[region], giant.size)


## The region whose perch is within `reach` of a spot, or "".
func perch_near(spot: Vector3, reach: float) -> String:
	for region in _birds:
		if spot.distance_to(perch_position(region)) < reach:
			return region
	return ""


func _make(region: String) -> void:
	var perch := Node3D.new()
	add_child(perch)
	var wood := Color(0.5, 0.36, 0.22)
	Build.cylinder(perch, 0.09, 0.12, 2.4, wood, Vector3(0.0, 1.2, 0.0))
	var bar := Build.cylinder(perch, 0.06, 0.06, 1.4, wood, Vector3(0.0, 2.4, 0.0))
	bar.rotation_degrees.z = 90.0
	var sign_label := Build.label(perch, "", Vector3(0.0, 3.6, 0.0), 44, Color(1.0, 0.97, 0.88))

	var bird := Node3D.new()
	add_child(bird)
	var feathers: Color = Color(0.95, 0.75, 0.3) if region == "back" else Color(0.55, 0.75, 0.9)
	Build.sphere(bird, 0.32, feathers, Vector3(0.0, 0.3, 0.0), Vector3(1.0, 1.0, 1.25))
	Build.sphere(bird, 0.2, feathers.lightened(0.15), Vector3(0.0, 0.58, -0.3))
	Build.sphere(bird, 0.07, Color(0.95, 0.5, 0.2), Vector3(0.0, 0.56, -0.52), Vector3(0.7, 0.7, 1.8), 0.0, 6)
	Build.sphere(bird, 0.04, Color(0.1, 0.1, 0.1), Vector3(-0.1, 0.64, -0.44), Vector3.ONE, 0.0, 6)
	Build.sphere(bird, 0.04, Color(0.1, 0.1, 0.1), Vector3(0.1, 0.64, -0.44), Vector3.ONE, 0.0, 6)
	var wings: Array = []
	for side in [-1.0, 1.0]:
		var wing := Build.sphere(bird, 0.26, feathers.darkened(0.15), Vector3(0.3 * side, 0.36, 0.05), Vector3(1.3, 0.2, 0.8))
		wings.append(wing)

	_birds[region] = {
		"region": region,
		"id": Game.FIRST_BIRD_ID + Balance.REGION_ORDER.find(region),
		"perch": perch,
		"label": sign_label,
		"label_text": "",
		"bird": bird,
		"wings": wings,
		"tile": -1,
		"from": Vector3.ZERO,
		"along": 1.0,
		"flight_time": 1.0,
		"at_perch": true,
		"wait": 1.0,
	}
	bird.position = _perch_top(region)


func _perch_top(region: String) -> Vector3:
	return perch_position(region) + Vector3(0.0, 2.45, 0.0)


func _think(bird: Dictionary, delta: float) -> void:
	var region: String = bird["region"]
	var node: Node3D = bird["bird"]
	bird["perch"].position = perch_position(region)

	var crop: String = Game.bird_crop(region)
	var text := "%s seed bird\nSowing: %s" % [Balance.REGIONS[region]["name"],
		Balance.PLANTS[crop]["name"] if crop != "" else "nothing (resting)"]
	if text != bird["label_text"]:
		bird["label_text"] = text
		bird["label"].text = text

	# Flying: a gentle arc from where it was to where it is going.
	if bird["along"] < 1.0:
		bird["along"] = minf(1.0, bird["along"] + delta / bird["flight_time"])
		var target: Vector3 = _target(bird)
		var along: float = bird["along"]
		var spot: Vector3 = bird["from"].lerp(target, along)
		spot.y += 2.5 * sin(along * PI)
		var heading: Vector3 = target - bird["from"]
		if heading.length() > 0.1:
			node.rotation.y = atan2(-heading.x, -heading.z)
		node.position = spot
		for i in bird["wings"].size():
			bird["wings"][i].rotation.z = sin(_time * 22.0) * 0.9 * (1.0 if i == 0 else -1.0)
		if along >= 1.0:
			_land(bird)
		return

	for wing in bird["wings"]:
		wing.rotation.z = 0.0
	if bird["at_perch"]:
		node.position = _perch_top(region)
	bird["wait"] -= delta
	if bird["wait"] > 0.0:
		return
	var tile: int = _find_empty_tile(region) if crop != "" else -1
	if tile >= 0:
		_fly(bird, tile)
	elif not bird["at_perch"]:
		_fly(bird, -1)   # nothing left to sow: back to the perch
	else:
		bird["wait"] = 1.0


func _target(bird: Dictionary) -> Vector3:
	if bird["tile"] >= 0:
		return garden.tile_position(bird["tile"]) + Vector3(0.0, 0.1, 0.0)
	return _perch_top(bird["region"])


func _fly(bird: Dictionary, tile: int) -> void:
	bird["tile"] = tile
	bird["from"] = bird["bird"].position
	bird["at_perch"] = false
	bird["along"] = 0.0
	bird["flight_time"] = maxf(0.4, bird["from"].distance_to(_target(bird)) / FLY_SPEED)


func _land(bird: Dictionary) -> void:
	if bird["tile"] >= 0:
		Game.request_plant(bird["id"], bird["tile"], Game.bird_crop(bird["region"]))
		bird["tile"] = -1
		bird["wait"] = Balance.BIRD_PECK_TIME
	else:
		bird["at_perch"] = true
		bird["wait"] = 1.0


func _find_empty_tile(region: String) -> int:
	var best := -1
	var best_distance := INF
	var here: Vector3 = _birds[region]["bird"].position
	for i in Game.unlocked_tiles():
		if Game.tile_region(i) != region or Game.tiles[i]["plant"] != "":
			continue
		var distance: float = here.distance_to(garden.tile_position(i))
		if distance < best_distance:
			best = i
			best_distance = distance
	return best
