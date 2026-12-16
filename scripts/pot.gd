extends Node3D
## Draws the cooking pot beside the giant's mouth. Like the garden, this script only
## shows what is in the game data (Game.pot_items, Game.pot_cooking, Game.pot_ready).

const CLAY := Color(0.55, 0.36, 0.28)
const STONE := Color(0.6, 0.62, 0.66)
const BROTH := Color(0.75, 0.8, 0.6)
const FLAME := Color(1.0, 0.6, 0.2)

var giant: Node3D

var _root: Node3D
var _broth: MeshInstance3D
var _flames: Array = []
var _bubbles: Array = []
var _label: Label3D
var _spoon: Node3D
var _cook: Node3D
var _cook_label: Label3D
var _time := 0.0


func _ready() -> void:
	_root = Node3D.new()
	add_child(_root)
	# Three hearth stones, a fire, and a fat clay pot on top.
	for i in 3:
		var angle := TAU * i / 3.0
		Build.sphere(_root, 0.45, STONE, Vector3(cos(angle) * 1.1, 0.25, sin(angle) * 1.1), Vector3(1.0, 0.7, 1.0), 0.0, 8)
	for i in 4:
		var angle := TAU * i / 4.0 + 0.4
		_flames.append(Build.sphere(_root, 0.28, FLAME, Vector3(cos(angle) * 0.45, 0.3, sin(angle) * 0.45), Vector3(0.7, 1.4, 0.7), 1.2, 6))
	Build.sphere(_root, 1.25, CLAY, Vector3(0.0, 1.25, 0.0), Vector3(1.0, 0.8, 1.0), 0.0, 14)
	Build.cylinder(_root, 1.05, 0.95, 0.3, CLAY.darkened(0.15), Vector3(0.0, 2.1, 0.0))
	_broth = Build.cylinder(_root, 0.95, 0.95, 0.06, BROTH, Vector3(0.0, 2.24, 0.0))
	_broth.material_override = _broth.material_override.duplicate()   # its colour changes
	for i in 5:
		_bubbles.append(Build.sphere(_root, 0.14, BROTH.lightened(0.3), Vector3.ZERO, Vector3.ONE, 0.2, 6))
	# A wooden spoon that goes round while the pot cooks.
	_spoon = Node3D.new()
	_spoon.position = Vector3(0.0, 2.2, 0.0)
	_root.add_child(_spoon)
	var handle := Build.cylinder(_spoon, 0.05, 0.05, 1.6, Color(0.7, 0.55, 0.35), Vector3(0.5, 0.6, 0.0))
	handle.rotation_degrees.z = -25.0
	# The tinyfolk cook, on a stool beside the pot, in a tall white hat.
	_cook = Node3D.new()
	_cook.position = Vector3(1.9, 0.0, 0.6)
	_root.add_child(_cook)
	Build.cylinder(_cook, 0.35, 0.4, 0.9, Color(0.6, 0.44, 0.28), Vector3(0.0, 0.45, 0.0))
	Build.sphere(_cook, 0.3, Color(0.95, 0.95, 0.92), Vector3(0.0, 1.3, 0.0), Vector3(1.0, 1.3, 1.0))
	Build.sphere(_cook, 0.22, Color(0.96, 0.8, 0.66), Vector3(0.0, 1.85, 0.0))
	Build.cylinder(_cook, 0.2, 0.17, 0.35, Color(1.0, 1.0, 1.0), Vector3(0.0, 2.2, 0.0))
	Build.sphere(_cook, 0.26, Color(1.0, 1.0, 1.0), Vector3(0.0, 2.45, 0.0), Vector3(1.0, 0.7, 1.0))
	_cook_label = Build.label(_cook, "", Vector3(0.0, 3.2, 0.0), 34, Color(0.85, 1.0, 0.85))
	_label = Build.label(_root, "", Vector3(0.0, 4.1, 0.0), 44, Color(1.0, 0.95, 0.8))


## Where the pot stands in the world right now (it moves out as the giant grows).
func spot() -> Vector3:
	return GiantShape.pot_position(giant.size)


func _process(delta: float) -> void:
	visible = Game.has_upgrade("cooking_pot")
	if not visible:
		return
	_time += delta
	_root.position = spot()
	var cooking := not Game.pot_cooking.is_empty()
	var colour := BROTH
	if cooking:
		colour = Balance.DISHES[Game.pot_cooking["dish"]]["color"]
	elif not Game.pot_ready.is_empty():
		colour = Balance.DISHES[Game.pot_ready.back()]["color"]
	elif not Game.pot_items.is_empty():
		colour = PlantVisuals.color_of(Game.pot_items.back()).lerp(BROTH, 0.5)
	(_broth.material_override as StandardMaterial3D).albedo_color = colour
	for i in _flames.size():
		var lick: float = 1.0 + 0.25 * sin(_time * 9.0 + i * 1.7)
		_flames[i].scale = Vector3(0.7, 1.4 * lick * (1.3 if cooking else 0.8), 0.7)
	for i in _bubbles.size():
		var bubble: MeshInstance3D = _bubbles[i]
		bubble.visible = cooking
		var rise: float = fmod(_time * 1.3 + i * 0.37, 1.0)
		bubble.position = Vector3(cos(i * 2.4) * 0.55, 2.3 + rise * 0.6, sin(i * 2.4) * 0.55)
		bubble.scale = Vector3.ONE * (1.0 - rise * 0.6)
	if cooking:
		_spoon.rotation.y += delta * 4.0
	_label.text = _status()
	_cook.visible = Game.has_upgrade("cook")
	if _cook.visible:
		_cook_label.text = Game.cook_status()
		# The cook bobs up and down while it works.
		_cook.position.y = 0.12 * absf(sin(_time * 6.0)) if cooking else 0.0


func _status() -> String:
	if not Game.pot_ready.is_empty():
		return "Ready: %d x %s" % [Game.pot_ready.size(), Balance.item_name(Game.pot_ready.back())]
	if not Game.pot_cooking.is_empty():
		return "Cooking %s..." % Balance.item_name(Game.pot_cooking["dish"])
	if Game.pot_items.is_empty():
		return "Cooking pot"
	var parts: Array = []
	for plant_id in Game.pot_kinds():
		parts.append("%s x%d" % [Balance.item_name(plant_id), Game.pot_items.count(plant_id)])
	return "In the pot:\n" + ", ".join(parts)
