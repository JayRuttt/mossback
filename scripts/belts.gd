extends Node3D
## Draws the vine belts. Like the garden, this script only shows what is in the game
## data (Game.belts): one vine per belt, with the food that is riding along it.

const VINE := Color(0.36, 0.58, 0.28)
const VINE_DARK := Color(0.25, 0.43, 0.21)

var giant: Node3D

var _models: Array = []   # one Dictionary per belt: {"key", "root", "path", "riders", "label"}


func _process(_delta: float) -> void:
	# Belts are built for a size-1 giant and grow with it, like the chute.
	scale = Vector3.ONE * giant.size
	while _models.size() > Game.belts.size():
		_models.pop_back()["root"].queue_free()
	for i in Game.belts.size():
		var belt: Dictionary = Game.belts[i]
		var key := "%s>%s" % [Game.belt_point(belt["from"]), Game.belt_point(belt["to"])]
		if i >= _models.size():
			_models.append(_make(belt, key))
		elif _models[i]["key"] != key:
			_models[i]["root"].queue_free()
			_models[i] = _make(belt, key)
		_show_riders(_models[i], belt)


func _make(belt: Dictionary, key: String) -> Dictionary:
	var root := Node3D.new()
	add_child(root)
	var from: Vector3 = Game.belt_point(belt["from"])
	var to: Vector3 = Game.belt_point(belt["to"])
	# The belt runs in a straight line on the map, but rides over any bumps in
	# the giant on the way.
	var steps := maxi(2, int(ceil(from.distance_to(to) / 2.0)))
	var path: Array = []
	for i in steps + 1:
		var along := float(i) / steps
		var spot := from.lerp(to, along)
		if i > 0 and i < steps:
			var ground := maxf(0.0, GiantShape.height(spot.x, spot.z, 1.0))
			spot.y = maxf(ground + 0.45, spot.y - 1.2)
		path.append(spot)
	for i in path.size() - 1:
		var a: Vector3 = path[i]
		var b: Vector3 = path[i + 1]
		var length := a.distance_to(b)
		for offset in [-0.28, 0.0, 0.28]:
			var wide: float = 0.24 if offset == 0.0 else 0.08
			var rail := Build.cylinder(root, wide, wide, length, VINE_DARK if offset == 0.0 else VINE)
			rail.look_at_from_position((a + b) * 0.5, b, Vector3.UP)
			rail.rotate_object_local(Vector3.RIGHT, PI * 0.5)
			rail.translate_object_local(Vector3(offset, 0.0, 0.1 if offset != 0.0 else 0.0))
			if offset == 0.0:
				rail.scale = Vector3(1.0, 1.0, 0.25)
		# A leafy knot at each join, and a post down to the ground under it.
		Build.sphere(root, 0.3, VINE, b, Vector3(1.0, 0.7, 1.0), 0.0, 8)
		var ground_b := maxf(0.0, GiantShape.height(b.x, b.z, 1.0))
		if i < path.size() - 2 and b.y - ground_b > 0.7:
			Build.cylinder(root, 0.07, 0.09, b.y - ground_b, VINE_DARK, Vector3(b.x, (b.y + ground_b) * 0.5, b.z))
	Build.sphere(root, 0.34, VINE.lightened(0.15), path[0], Vector3(1.0, 0.7, 1.0), 0.0, 8)
	var label := Build.label(root, "", (from + to) * 0.5 + Vector3(0.0, 2.2, 0.0), 40, Color(1.0, 0.85, 0.6))
	return {"key": key, "root": root, "path": path, "riders": [], "label": label}


func _show_riders(model: Dictionary, belt: Dictionary) -> void:
	var riders: Array = model["riders"]
	var items: Array = belt["items"]
	while riders.size() > items.size():
		riders.pop_back().queue_free()
	var time := Game.belt_time(belt)
	for i in items.size():
		if i >= riders.size():
			var holder := Node3D.new()
			model["root"].add_child(holder)
			holder.set_meta("item", "")
			riders.append(holder)
		var rider: Node3D = riders[i]
		if rider.get_meta("item") != items[i]["item"]:
			for child in rider.get_children():
				child.queue_free()
			rider.add_child(PlantVisuals.make_item(items[i]["item"]))
			rider.set_meta("item", items[i]["item"])
		var along: float = 1.0 - clampf(items[i]["time_left"] / time, 0.0, 1.0)
		rider.position = _point_at(model["path"], along) + Vector3(0.0, 0.32, 0.0)
	model["label"].text = "Belt is waiting for room" if belt["blocked"] else ""


## The spot a fraction of the way along a belt (0 is the start, 1 is the end).
func _point_at(path: Array, along: float) -> Vector3:
	var total := 0.0
	for i in path.size() - 1:
		total += path[i].distance_to(path[i + 1])
	var wanted := along * total
	for i in path.size() - 1:
		var length: float = path[i].distance_to(path[i + 1])
		if wanted <= length:
			return path[i].lerp(path[i + 1], wanted / length)
		wanted -= length
	return path[path.size() - 1]
