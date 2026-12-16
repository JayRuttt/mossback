class_name Models
## Loads the scenery models from the assets folder: trees, rocks, buildings and
## kitchen bits. CREDITS.md says who made each pack (they are all free to use).
##
##   Models.place(self, "village/barrel.gltf", Vector3(2, 0, 0), 6.0)

## The nature models come in dull colours. These are our brighter ones.
const NATURE_COLORS := {
	"Green": Color(0.42, 0.68, 0.34), "DarkGreen": Color(0.32, 0.56, 0.3),
	"Wood": Color(0.5, 0.36, 0.26), "LightWood": Color(0.72, 0.56, 0.4),
	"White": Color(0.93, 0.91, 0.86), "Black": Color(0.28, 0.25, 0.23),
	"Rock": Color(0.62, 0.65, 0.7), "Leaves": Color(0.5, 0.66, 0.36),
	"Yellow": Color(1.0, 0.85, 0.35), "Cyan": Color(1.0, 0.6, 0.7), "Pink": Color(1.0, 0.6, 0.75),
	"Mushroom_Top": Color(0.82, 0.4, 0.42), "Mushroom_Bottom": Color(0.93, 0.9, 0.8),
	"Red": Color(0.82, 0.4, 0.45), "Mushroom1": Color(0.93, 0.9, 0.8),
}

static var _scenes := {}     # models we have already loaded
static var _tints := {}      # tinted copies of materials, so they are made only once


## Makes one model. `size` is how much bigger than the model's own size.
## `colors` swaps a nature model's colours, for example {"Green": Color.RED}.
static func make(file: String, size: float = 1.0, colors: Dictionary = {}) -> Node3D:
	if not _scenes.has(file):
		_scenes[file] = load("res://assets/" + file)
	var model: Node3D = _scenes[file].instantiate()
	model.scale = Vector3.ONE * size
	if file.ends_with(".glb"):
		_paint(model, colors)    # the Quaternius models are plain colours we can swap
	return model


## Makes a model and puts it in the world. `turn` spins it round (in radians).
static func place(parent: Node, file: String, spot: Vector3, size: float = 1.0,
		turn: float = 0.0, colors: Dictionary = {}) -> Node3D:
	var model := make(file, size, colors)
	model.position = spot
	model.rotation.y = turn
	parent.add_child(model)
	return model


## Washes a whole model with one colour (used for grey rain clouds).
static func tint(model: Node3D, color: Color) -> void:
	for mesh: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		for surface in mesh.mesh.get_surface_count():
			var original: Material = mesh.mesh.surface_get_material(surface)
			if not original is BaseMaterial3D:
				continue
			var key := "%d|%s" % [original.get_instance_id(), color.to_html()]
			if not _tints.has(key):
				var copy: BaseMaterial3D = original.duplicate()
				copy.albedo_color = color
				_tints[key] = copy
			mesh.set_surface_override_material(surface, _tints[key])


static func _paint(model: Node3D, colors: Dictionary) -> void:
	for mesh: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		for surface in mesh.mesh.get_surface_count():
			var original: Material = mesh.mesh.surface_get_material(surface)
			if original == null:
				continue
			# Names can end in ".001" and so on. Only the first part matters.
			var color_name := original.resource_name.get_slice(".", 0)
			if colors.has(color_name):
				mesh.set_surface_override_material(surface, Build.mat(colors[color_name]))
			elif NATURE_COLORS.has(color_name):
				mesh.set_surface_override_material(surface, Build.mat(NATURE_COLORS[color_name]))
