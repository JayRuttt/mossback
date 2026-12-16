extends Node3D
## Draws the specialist kitchens in the village: the baker's oven, the stew-maker's
## cauldron and the pickler's barrel. It only shows what is in Game.kitchens.

const BRICK := Color(0.72, 0.42, 0.33)
const IRON := Color(0.28, 0.3, 0.34)
const WOOD := Color(0.62, 0.44, 0.28)
const HATS := {"baker": Color(1.0, 1.0, 1.0), "stewmaker": Color(0.85, 0.35, 0.3), "pickler": Color(0.45, 0.65, 0.35),
	"feast": Color(0.9, 0.75, 0.3)}
## Which character model each cook uses (see characters.gd).
const COOK_MODELS := {"baker": "wizard", "stewmaker": "bear", "pickler": "knight", "feast": "wizard"}

var giant: Node3D

var _models := {}   # kitchen id -> {"root", "label", "cook", "glow"}
var _time := 0.0


func _process(delta: float) -> void:
	_time += delta
	for id in Game.open_kitchens():
		if not _models.has(id):
			_models[id] = _make(id)
		var model: Dictionary = _models[id]
		var k: Dictionary = Game.kitchen(id)
		model["root"].position = Game.kitchen_position(id) * giant.size
		var busy: bool = not k["cooking"].is_empty()
		# The cook fusses about while it works, and the fire or brine glows.
		Characters.play(model["cook"], "Interact" if busy else "Idle")
		model["glow"].visible = busy
		var text: String = "%s\n%s" % [Balance.KITCHENS[id]["title"], Game.kitchen_status(id)]
		if not k["ready"].is_empty():
			text += "\nReady: %d" % k["ready"].size()
		model["label"].text = text


func _make(id: String) -> Dictionary:
	var root := Node3D.new()
	add_child(root)
	var glow: MeshInstance3D
	match id:
		"baker":
			# A brick dome oven with a dark mouth and a chimney.
			Build.sphere(root, 1.5, BRICK, Vector3(0.0, 0.7, 0.0), Vector3(1.0, 0.95, 1.0), 0.0, 12)
			Build.box(root, Vector3(3.2, 0.7, 3.0), BRICK.darkened(0.15), Vector3(0.0, 0.35, 0.0))
			Build.sphere(root, 0.6, Color(0.1, 0.08, 0.08), Vector3(0.0, 1.0, 1.25), Vector3(1.0, 0.8, 0.4), 0.0, 8)
			Build.cylinder(root, 0.25, 0.3, 1.4, BRICK.darkened(0.2), Vector3(0.0, 2.6, -0.4))
			glow = Build.sphere(root, 0.45, Color(1.0, 0.6, 0.2), Vector3(0.0, 1.0, 1.3), Vector3(1.0, 0.7, 0.3), 1.4, 8)
		"stewmaker":
			# A very wide iron cauldron on stones.
			for i in 4:
				var angle := TAU * i / 4.0
				Build.sphere(root, 0.5, Color(0.6, 0.62, 0.66), Vector3(cos(angle) * 1.5, 0.25, sin(angle) * 1.5), Vector3(1.0, 0.7, 1.0), 0.0, 8)
			Build.sphere(root, 1.7, IRON, Vector3(0.0, 1.3, 0.0), Vector3(1.0, 0.65, 1.0), 0.0, 14)
			Build.cylinder(root, 1.5, 1.4, 0.25, IRON.lightened(0.1), Vector3(0.0, 2.05, 0.0))
			Build.cylinder(root, 1.35, 1.35, 0.06, Color(0.7, 0.55, 0.35), Vector3(0.0, 2.18, 0.0))
			glow = Build.sphere(root, 0.9, Color(1.0, 0.6, 0.2), Vector3(0.0, 0.35, 0.0), Vector3(1.0, 0.5, 1.0), 1.2, 8)
		"feast":
			# A long table with a cloth, plates and a candle.
			Build.box(root, Vector3(4.2, 0.15, 1.8), WOOD.lightened(0.1), Vector3(0.0, 1.0, 0.0))
			Build.box(root, Vector3(3.4, 0.04, 1.9), Color(0.95, 0.93, 0.85), Vector3(0.0, 1.09, 0.0))
			for x in [-1.8, 1.8]:
				for z in [-0.7, 0.7]:
					Build.cylinder(root, 0.09, 0.09, 1.0, WOOD.darkened(0.2), Vector3(x, 0.5, z))
			for i in 4:
				Build.cylinder(root, 0.3, 0.22, 0.05, Color(0.85, 0.9, 0.95), Vector3(-1.2 + i * 0.8, 1.14, 0.3 if i % 2 == 0 else -0.3))
			Build.cylinder(root, 0.06, 0.06, 0.5, Color(0.95, 0.9, 0.7), Vector3(0.0, 1.36, 0.0))
			glow = Build.sphere(root, 0.12, Color(1.0, 0.75, 0.3), Vector3(0.0, 1.7, 0.0), Vector3(0.8, 1.4, 0.8), 1.6, 6)
		_:
			# The pickler: a big barrel on its end and two small ones beside it.
			Build.cylinder(root, 1.1, 1.1, 2.0, WOOD, Vector3(0.0, 1.0, 0.0))
			for y in [0.4, 1.0, 1.6]:
				Build.cylinder(root, 1.14, 1.14, 0.1, IRON, Vector3(0.0, y, 0.0))
			Build.cylinder(root, 0.5, 0.5, 0.9, WOOD.lightened(0.1), Vector3(1.6, 0.45, 0.5))
			Build.cylinder(root, 0.5, 0.5, 0.9, WOOD.darkened(0.1), Vector3(-1.5, 0.45, -0.6))
			glow = Build.cylinder(root, 0.95, 0.95, 0.06, Color(0.6, 0.8, 0.35), Vector3(0.0, 2.02, 0.0), 0.8)
	# The cook, in a hat of its own colour.
	var cook := Characters.make(COOK_MODELS.get(id, "wizard"), 1.3)
	Characters.add_cook_hat(cook, HATS[id])
	var holder := Node3D.new()
	holder.position = Vector3(2.3, 0.0, 1.2)
	holder.rotation.y = atan2(2.3, 1.2)   # facing the kitchen
	root.add_child(holder)
	holder.add_child(cook)
	var label := Build.label(root, "", Vector3(0.0, 4.3, 0.0), 38, Color(1.0, 0.95, 0.8))
	return {"root": root, "label": label, "cook": cook, "glow": glow}
