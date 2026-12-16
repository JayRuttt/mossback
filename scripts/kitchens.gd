extends Node3D
## Draws the specialist kitchens in the village: the baker's oven, the stew-maker's
## cauldron and the pickler's barrel. It only shows what is in Game.kitchens.

const BRICK := Color(0.72, 0.42, 0.33)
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
			# Fresh buns and sacks of flour beside the oven.
			Models.place(root, "kitchen/crate_buns.gltf", Vector3(-2.4, 0.0, 1.0), 0.6, 0.4)
			Models.place(root, "village/sack.gltf", Vector3(-2.2, 0.0, -0.6), 7.0, 1.0)
			Models.place(root, "village/sack.gltf", Vector3(-2.5, 0.42, -0.5), 7.0, 2.2)
		"stewmaker":
			# A very wide iron cauldron on stones.
			for i in 4:
				var angle := TAU * i / 4.0
				Build.sphere(root, 0.5, Color(0.6, 0.62, 0.66), Vector3(cos(angle) * 1.5, 0.25, sin(angle) * 1.5), Vector3(1.0, 0.7, 1.0), 0.0, 8)
			Models.place(root, "kitchen/pot_A_stew.gltf", Vector3(0.0, 0.45, 0.0), 3.0)
			Models.place(root, "kitchen/crate_carrots.gltf", Vector3(-2.6, 0.0, 1.2), 0.6, 0.5)
			glow = Build.sphere(root, 0.9, Color(1.0, 0.6, 0.2), Vector3(0.0, 0.35, 0.0), Vector3(1.0, 0.5, 1.0), 1.2, 8)
		"feast":
			# A big round table laid for a feast, with stools and a candle.
			Models.place(root, "kitchen/table_round_A.gltf", Vector3.ZERO, 1.2)
			for i in 4:
				var angle := TAU * i / 4.0 + 0.4
				var seat := Vector3(cos(angle), 0.0, sin(angle))
				Models.place(root, "kitchen/%s.gltf" % ["food_dinner", "food_stew", "plate", "food_stew"][i],
					seat * 1.1 + Vector3(0.0, 1.2, 0.0), 0.6, -angle)
				if i != 0:    # the cook stands where the fourth stool would be
					Models.place(root, "kitchen/chair_stool.gltf", seat * 2.5, 1.1)
			Build.cylinder(root, 0.06, 0.06, 0.5, Color(0.95, 0.9, 0.7), Vector3(0.0, 1.45, 0.0))
			glow = Build.sphere(root, 0.12, Color(1.0, 0.75, 0.3), Vector3(0.0, 1.8, 0.0), Vector3(0.8, 1.4, 0.8), 1.6, 6)
		_:
			# The pickler: a big barrel on its end, with jars of pickles beside it.
			Models.place(root, "village/barrel.gltf", Vector3.ZERO, 10.0)
			Models.place(root, "village/barrel.gltf", Vector3(-1.7, 0.0, -0.7), 4.5)
			Models.place(root, "kitchen/crate.gltf", Vector3(1.8, 0.0, -0.8), 0.6, 0.3)
			for i in 4:
				Models.place(root, "kitchen/jar_%s_large.gltf" % ["A", "B", "C", "D"][i],
					Vector3(1.5 + 0.55 * (i % 2), 0.48, -1.05 + 0.55 * (i / 2)), 0.9)
			glow = Build.cylinder(root, 0.8, 0.8, 0.06, Color(0.6, 0.8, 0.35), Vector3(0.0, 2.12, 0.0), 0.8)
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
