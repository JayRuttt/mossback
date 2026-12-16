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
const BOWL := Color(0.62, 0.45, 0.3)
const MELON := Color(0.98, 0.55, 0.25)
const MELON_STRIPE := Color(0.95, 0.8, 0.3)
const DEW := Color(0.5, 0.75, 0.98)
const PIP := Color(0.9, 0.25, 0.35)
const CLOVER := Color(0.35, 0.7, 0.45)
const CLOVER_BLOOM := Color(0.95, 0.75, 0.9)

static func color_of(plant_id: String) -> Color:
	if Balance.DISHES.has(plant_id):
		return Balance.DISHES[plant_id]["color"]
	match plant_id:
		"glowcap":
			return GLOWCAP
		"honeybell":
			return HONEY
		"beardberry":
			return BEARDBERRY
		"sunmelon":
			return MELON
		"dewcup":
			return DEW
		"pipberry":
			return PIP
		"humclover":
			return CLOVER_BLOOM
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
		"sunmelon":
			# One enormous striped melon on a nest of leaves.
			Build.sphere(root, 0.75, MELON, Vector3(0.0, 0.62, 0.0), Vector3(1.0, 0.85, 1.0), 0.15, 14)
			for i in 6:
				var stripe := Build.sphere(root, 0.76, MELON_STRIPE, Vector3(0.0, 0.62, 0.0), Vector3(0.08, 0.85, 1.0), 0.15, 10)
				stripe.rotation.y = PI * i / 6.0
			for i in 4:
				var angle := TAU * i / 4.0 + 0.5
				Build.sphere(root, 0.45, BUSH, Vector3(cos(angle) * 0.7, 0.08, sin(angle) * 0.7), Vector3(1.0, 0.2, 0.7), 0.0, 8).rotation.y = -angle
		"dewcup":
			# Tall blue cups that hold a drop of water.
			for i in 3:
				var angle := TAU * i / 3.0
				var base := Vector3(cos(angle) * 0.3, 0.0, sin(angle) * 0.3)
				var tall := 0.6 + 0.2 * i
				Build.cylinder(root, 0.04, 0.05, tall, BUSH, base + Vector3(0.0, tall * 0.5, 0.0))
				Build.cylinder(root, 0.22, 0.08, 0.26, DEW, base + Vector3(0.0, tall + 0.1, 0.0), 0.2)
				Build.sphere(root, 0.1, Color(0.85, 0.95, 1.0), base + Vector3(0.0, tall + 0.2, 0.0), Vector3.ONE, 0.5, 8)
		"pipberry":
			# A round bush dotted with small red pips.
			Build.sphere(root, 0.62, BUSH.lightened(0.1), Vector3(0.0, 0.5, 0.0), Vector3(1.0, 0.9, 1.0))
			Build.sphere(root, 0.4, BUSH, Vector3(0.35, 0.85, 0.1), Vector3.ONE)
			for i in 9:
				var angle := TAU * i / 9.0
				var spot := Vector3(cos(angle) * 0.55, 0.45 + 0.3 * sin(i * 2.3), sin(angle) * 0.55)
				Build.sphere(root, 0.1, PIP, spot, Vector3.ONE, 0.3, 6)
		"humclover":
			# A low carpet of clover with pale pink blooms.
			for i in 6:
				var angle := TAU * i / 6.0
				Build.sphere(root, 0.3, CLOVER, Vector3(cos(angle) * 0.45, 0.12, sin(angle) * 0.45), Vector3(1.0, 0.4, 1.0), 0.0, 8)
			Build.sphere(root, 0.35, CLOVER.darkened(0.1), Vector3(0.0, 0.14, 0.0), Vector3(1.0, 0.45, 1.0), 0.0, 8)
			for i in 4:
				var angle := TAU * i / 4.0 + 0.6
				var spot := Vector3(cos(angle) * 0.3, 0.38, sin(angle) * 0.3)
				Build.cylinder(root, 0.02, 0.02, 0.3, BUSH, spot - Vector3(0.0, 0.15, 0.0))
				Build.sphere(root, 0.11, CLOVER_BLOOM, spot, Vector3.ONE, 0.3, 8)
	return root

## One harvested item, small enough to carry.
static func make_item(plant_id: String) -> Node3D:
	var root := Node3D.new()
	if Balance.DISHES.has(plant_id):
		# Every dish is a little wooden bowl, filled with the dish's own colour.
		var food: Color = Balance.DISHES[plant_id]["color"]
		Build.cylinder(root, 0.3, 0.16, 0.2, BOWL, Vector3.ZERO)
		Build.sphere(root, 0.26, food, Vector3(0.0, 0.1, 0.0), Vector3(1.0, 0.45, 1.0), 0.25, 10)
		Build.sphere(root, 0.08, food.lightened(0.4), Vector3(0.08, 0.2, 0.04), Vector3.ONE, 0.3, 6)
		return root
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
		"sunmelon":
			Build.sphere(root, 0.3, MELON, Vector3.ZERO, Vector3(1.0, 0.85, 1.0), 0.15, 10)
			Build.sphere(root, 0.305, MELON_STRIPE, Vector3.ZERO, Vector3(0.1, 0.85, 1.0), 0.15, 8)
		"dewcup":
			Build.cylinder(root, 0.18, 0.07, 0.22, DEW, Vector3.ZERO, 0.2)
			Build.sphere(root, 0.09, Color(0.85, 0.95, 1.0), Vector3(0.0, 0.1, 0.0), Vector3.ONE, 0.5, 8)
		"pipberry":
			for i in 3:
				Build.sphere(root, 0.11, PIP, Vector3(cos(i * 2.1) * 0.1, 0.02 * i, sin(i * 2.1) * 0.1), Vector3.ONE, 0.3, 6)
		"humclover":
			Build.sphere(root, 0.16, CLOVER, Vector3.ZERO, Vector3(1.0, 0.5, 1.0), 0.0, 8)
			Build.sphere(root, 0.1, CLOVER_BLOOM, Vector3(0.0, 0.1, 0.0), Vector3.ONE, 0.3, 8)
	return root

static func _mushroom(parent: Node, pos: Vector3, size: float) -> void:
	Build.cylinder(parent, 0.09 * size, 0.12 * size, 0.5 * size, STEM, pos + Vector3(0.0, 0.25 * size, 0.0))
	Build.sphere(parent, 0.34 * size, GLOWCAP, pos + Vector3(0.0, 0.5 * size, 0.0),
		Vector3(1.0, 0.6, 1.0), 0.6, 10)
