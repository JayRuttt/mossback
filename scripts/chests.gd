extends Node3D
## Draws the storage chests. Like the garden, this script only shows what is in
## the game data (Game.chests). It checks every frame and makes the picture match.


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
		var fullness := float(items.size()) / Game.chest_capacity()
		model["lid"].rotation_degrees.x = 50.0 * fullness
		model["label"].text = _contents_text(items)


func _contents_text(items: Array) -> String:
	if items.is_empty():
		return "Chest (empty)"
	var lines: Array = []
	for plant_id in Balance.item_order():
		var count := items.count(plant_id)
		if count > 0:
			lines.append("%s x%d" % [Balance.item_name(plant_id), count])
	return "%s\n%d / %d" % [", ".join(lines), items.size(), Game.chest_capacity()]


func _make_chest() -> Dictionary:
	var root := Node3D.new()
	add_child(root)
	# A wooden crate. Its lid hinges at the back edge.
	Models.place(root, "kitchen/crate.gltf", Vector3.ZERO, 0.65)
	var lid := Node3D.new()
	lid.position = Vector3(0.0, 0.52, 0.65)
	root.add_child(lid)
	Models.place(lid, "kitchen/crate_lid.gltf", Vector3(0.0, 0.0, -0.65), 0.65)
	var label := Build.label(root, "", Vector3(0.0, 1.9, 0.0), 40, Color(1.0, 0.95, 0.8))
	return {"root": root, "lid": lid, "label": label}
