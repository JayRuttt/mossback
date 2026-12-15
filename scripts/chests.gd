extends Node3D
## Draws the storage chests. Like the garden, this script only shows what is in
## the game data (Game.chests). It checks every frame and makes the picture match.

const WOOD := Color(0.6, 0.42, 0.26)
const BAND := Color(0.9, 0.72, 0.3)

var giant: Node3D

var _models: Array = []   # One Dictionary of nodes per chest.


func _process(_delta: float) -> void:
	# Add or remove models until there is one per chest.
	while _models.size() < Game.chests.size():
		_models.append(_make_chest())
	while _models.size() > Game.chests.size():
		_models.pop_back()["root"].queue_free()

	for i in Game.chests.size():
		var chest: Dictionary = Game.chests[i]
		var model: Dictionary = _models[i]
		model["root"].position = Game.chest_position(i, giant.size)
		var items: Array = chest["items"]
		# The lid lifts a little the fuller the chest is.
		var fullness := float(items.size()) / Balance.CHEST_CAPACITY
		model["lid"].rotation_degrees.x = -50.0 * fullness
		model["label"].text = _contents_text(items)


func _contents_text(items: Array) -> String:
	if items.is_empty():
		return "Chest (empty)"
	var lines: Array = []
	for plant_id in Balance.PLANT_ORDER:
		var count := items.count(plant_id)
		if count > 0:
			lines.append("%s x%d" % [Balance.PLANTS[plant_id]["name"], count])
	return "%s\n%d / %d" % [", ".join(lines), items.size(), Balance.CHEST_CAPACITY]


func _make_chest() -> Dictionary:
	var root := Node3D.new()
	add_child(root)
	Build.box(root, Vector3(1.3, 0.7, 0.9), WOOD, Vector3(0.0, 0.35, 0.0))
	Build.box(root, Vector3(1.34, 0.12, 0.94), BAND, Vector3(0.0, 0.4, 0.0))
	# The lid hinges at the back edge.
	var lid := Node3D.new()
	lid.position = Vector3(0.0, 0.7, 0.45)
	root.add_child(lid)
	Build.box(lid, Vector3(1.36, 0.22, 0.96), WOOD.darkened(0.12), Vector3(0.0, 0.11, -0.45))
	Build.box(lid, Vector3(0.2, 0.2, 0.06), BAND, Vector3(0.0, 0.05, -0.93))
	var label := Build.label(root, "", Vector3(0.0, 1.9, 0.0), 40, Color(1.0, 0.95, 0.8))
	return {"root": root, "lid": lid, "label": label}
