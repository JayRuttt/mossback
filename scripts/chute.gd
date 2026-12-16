extends Node3D
## The vine chute: a slide from the giant's back, round the side of its head, to
## its mouth. This script only draws it. The food rolling down it is in
## Game.chute_items, and Game feeds it to the giant when it reaches the bottom.

const VINE := Color(0.33, 0.55, 0.25)
const VINE_DARK := Color(0.24, 0.42, 0.2)

var giant: Node3D

var _built := false
var _path: Array = []     # the corner points of the chute, for a size-1 giant
var _rolling: Array = []  # one little food model per item on its way down
var _label: Label3D
var _branch: Node3D   # the extra vine from the bottom of the chute to the cooking pot


func _process(_delta: float) -> void:
	if not Game.has_upgrade("vine_chute"):
		return
	if not _built:
		_build()
	scale = Vector3.ONE * giant.size

	# One model per rolling item, placed along the path by how far it has got.
	while _rolling.size() > Game.chute_items.size():
		_rolling.pop_back().queue_free()
	for i in Game.chute_items.size():
		var entry: Dictionary = Game.chute_items[i]
		if i >= _rolling.size():
			var holder := Node3D.new()
			add_child(holder)
			holder.set_meta("plant", "")
			_rolling.append(holder)
		var model: Node3D = _rolling[i]
		if model.get_meta("plant") != entry["plant"]:
			for child in model.get_children():
				child.queue_free()
			model.add_child(PlantVisuals.make_item(entry["plant"]))
			model.set_meta("plant", entry["plant"])
		var along: float = 1.0 - clampf(entry["time_left"] / Balance.CHUTE_TIME, 0.0, 1.0)
		model.position = _point_at(along) + Vector3(0.0, 0.3, 0.0)
		model.rotation.x = along * 40.0
	var title := "Vine chute (to the pot)" if Game.chute_to_pot else "Vine chute"
	_label.text = title if Game.chute_items.is_empty() else "%s\n%d rolling down" % [title, Game.chute_items.size()]
	_branch.visible = Game.chute_to_pot and Game.has_upgrade("cooking_pot")


## Where the top of the chute is (where you drop food in).
func hopper_position() -> Vector3:
	return GiantShape.on_surface(GiantShape.CHUTE_TOP, giant.size)


## Where food pops out at the bottom, beside the mouth.
func bottom_position() -> Vector3:
	return GiantShape.CHUTE_PATH[GiantShape.CHUTE_PATH.size() - 1] * giant.size


func _build() -> void:
	_built = true
	# The first points hug the giant's back. The rest hang in the air round the head.
	_path = [GiantShape.on_surface(GiantShape.CHUTE_TOP, 1.0) + Vector3(0.0, 0.9, 0.0)]
	for point in GiantShape.CHUTE_PATH:
		var spot: Vector3 = point
		if spot.y < 0.0:   # a negative height means "sit on the surface here"
			spot = GiantShape.on_surface(spot, 1.0) + Vector3(0.0, 0.5, 0.0)
		_path.append(spot)

	for i in _path.size() - 1:
		var from: Vector3 = _path[i]
		var to: Vector3 = _path[i + 1]
		var length := from.distance_to(to)
		# A trough made of two vine rails with a leafy floor between them.
		for offset in [-0.35, 0.0, 0.35]:
			var rail := Build.cylinder(self, 0.12 if offset != 0.0 else 0.3, 0.12 if offset != 0.0 else 0.3,
				length, VINE if offset != 0.0 else VINE_DARK)
			rail.look_at_from_position((from + to) * 0.5, to, Vector3.UP)
			rail.rotate_object_local(Vector3.RIGHT, PI * 0.5)
			rail.translate_object_local(Vector3(offset, 0.0, 0.14 if offset != 0.0 else 0.0))
			if offset == 0.0:
				rail.scale = Vector3(1.0, 1.0, 0.25)
		# A knot of leaves at every corner hides the joins.
		Build.sphere(self, 0.42, VINE, to, Vector3(1.0, 0.7, 1.0), 0.0, 8)

	# A side branch from the bottom of the chute over to the cooking pot. It only
	# shows when the chute is set to fill the pot.
	_branch = Node3D.new()
	add_child(_branch)
	var start: Vector3 = _path[_path.size() - 1]
	var finish: Vector3 = GiantShape.pot_position(1.0) + Vector3(0.0, 2.6, 0.0)
	var middle: Vector3 = (start + finish) * 0.5 + Vector3(0.0, 1.0, -1.5)
	for pair in [[start, middle], [middle, finish]]:
		var vine := Build.cylinder(_branch, 0.2, 0.2, pair[0].distance_to(pair[1]), VINE_DARK)
		vine.look_at_from_position((pair[0] + pair[1]) * 0.5, pair[1], Vector3.UP)
		vine.rotate_object_local(Vector3.RIGHT, PI * 0.5)
	Build.sphere(_branch, 0.36, VINE, middle, Vector3(1.0, 0.7, 1.0), 0.0, 8)

	# The hopper at the top: a big leafy funnel to drop food into.
	var top: Vector3 = _path[0]
	Build.cylinder(self, 1.1, 0.5, 0.9, VINE, top + Vector3(0.0, 0.1, 0.0))
	Build.cylinder(self, 0.85, 0.4, 0.2, Color(0.12, 0.2, 0.1), top + Vector3(0.0, 0.47, 0.0))
	for k in 5:
		var angle := TAU * k / 5.0
		Build.sphere(self, 0.4, VINE.lightened(0.15), top + Vector3(cos(angle) * 1.1, 0.5, sin(angle) * 1.1),
			Vector3(1.0, 0.25, 0.6), 0.0, 8).rotation.y = -angle
	_label = Build.label(self, "Vine chute", top + Vector3(0.0, 2.2, 0.0), 44, Color(1.0, 0.97, 0.88))


## The spot a fraction of the way down the chute (0 is the top, 1 is the bottom).
func _point_at(along: float) -> Vector3:
	var total := 0.0
	for i in _path.size() - 1:
		total += _path[i].distance_to(_path[i + 1])
	var wanted := along * total
	for i in _path.size() - 1:
		var length: float = _path[i].distance_to(_path[i + 1])
		if wanted <= length:
			return _path[i].lerp(_path[i + 1], wanted / length)
		wanted -= length
	return _path[_path.size() - 1]
