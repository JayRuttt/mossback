class_name PlantVisuals
## Makes the little 3D models for plants and food out of simple shapes.
## To restyle a plant, change the shapes and colours here.

const MOSS := Color(0.45, 0.72, 0.32)
const MOSS_DARK := Color(0.33, 0.58, 0.27)
const STEM := Color(0.93, 0.9, 0.8)
const GLOWCAP := Color(0.3, 0.85, 0.8)
const BUSH := Color(0.3, 0.55, 0.3)
const HONEY := Color(0.98, 0.72, 0.2)
const WHISKER := Color(0.88, 0.9, 0.82)
const BEARDBERRY := Color(0.55, 0.35, 0.8)

static func color_of(plant_id: String) -> Color:
	match plant_id:
		"glowcap":
			return GLOWCAP
		"honeybell":
			return HONEY
		"beardberry":
			return BEARDBERRY
	return MOSS

## A full-grown plant standing on its soil patch, about a metre across.
static func make_plant(plant_id: String) -> Node3D:
	var root := Node3D.new()
	match plant_id:
		"moss":
			Build.sphere(root, 0.5, MOSS, Vector3(0.0, 0.3, 0.0), Vector3(1.0, 0.7, 1.0))
			Build.sphere(root, 0.35, MOSS_DARK, Vector3(0.45, 0.2, 0.2), Vector3(1.0, 0.7, 1.0))
			Build.sphere(root, 0.3, MOSS, Vector3(-0.4, 0.18, -0.3), Vector3(1.0, 0.7, 1.0))
		"glowcap":
			_mushroom(root, Vector3(0.0, 0.0, 0.0), 1.0)
			_mushroom(root, Vector3(0.45, 0.0, 0.25), 0.6)
			_mushroom(root, Vector3(-0.35, 0.0, -0.3), 0.75)
		"honeybell":
			Build.sphere(root, 0.55, BUSH, Vector3(0.0, 0.45, 0.0), Vector3(1.0, 0.85, 1.0))
			for i in 6:
				var angle := TAU * i / 6.0
				var spot := Vector3(cos(angle) * 0.45, 0.5 + 0.2 * sin(i * 2.1), sin(angle) * 0.45)
				Build.sphere(root, 0.14, HONEY, spot, Vector3.ONE, 0.3, 8)
		"beardberry":
			# A pale, whiskery tuft with purple berries tangled in it.
			Build.sphere(root, 0.5, WHISKER, Vector3(0.0, 0.4, 0.0), Vector3(0.9, 1.0, 0.9))
			Build.sphere(root, 0.3, WHISKER.darkened(0.08), Vector3(0.3, 0.75, 0.1), Vector3(0.8, 1.2, 0.8))
			Build.sphere(root, 0.28, WHISKER.darkened(0.05), Vector3(-0.3, 0.7, -0.15), Vector3(0.8, 1.2, 0.8))
			for i in 5:
				var angle := TAU * i / 5.0 + 0.4
				var spot := Vector3(cos(angle) * 0.42, 0.35 + 0.18 * sin(i * 1.7), sin(angle) * 0.42)
				Build.sphere(root, 0.15, BEARDBERRY, spot, Vector3.ONE, 0.25, 8)
	return root

## One harvested item, small enough to carry.
static func make_item(plant_id: String) -> Node3D:
	var root := Node3D.new()
	match plant_id:
		"moss":
			Build.sphere(root, 0.24, MOSS, Vector3.ZERO, Vector3(1.0, 0.75, 1.0), 0.0, 8)
			Build.sphere(root, 0.12, MOSS_DARK, Vector3(0.14, 0.06, 0.08), Vector3.ONE, 0.0, 8)
		"glowcap":
			var mushroom := Node3D.new()
			root.add_child(mushroom)
			mushroom.position.y = -0.14
			_mushroom(mushroom, Vector3.ZERO, 0.55)
		"honeybell":
			Build.sphere(root, 0.2, HONEY, Vector3.ZERO, Vector3.ONE, 0.3, 8)
			Build.box(root, Vector3(0.16, 0.03, 0.08), BUSH, Vector3(0.05, 0.2, 0.0))
		"beardberry":
			Build.sphere(root, 0.2, BEARDBERRY, Vector3.ZERO, Vector3.ONE, 0.25, 8)
			Build.sphere(root, 0.1, WHISKER, Vector3(0.0, 0.18, 0.0), Vector3(1.0, 1.4, 1.0), 0.0, 6)
	return root

static func _mushroom(parent: Node, pos: Vector3, size: float) -> void:
	Build.cylinder(parent, 0.09 * size, 0.12 * size, 0.5 * size, STEM, pos + Vector3(0.0, 0.25 * size, 0.0))
	Build.sphere(parent, 0.34 * size, GLOWCAP, pos + Vector3(0.0, 0.5 * size, 0.0),
		Vector3(1.0, 0.6, 1.0), 0.6, 10)
