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
const PEPPER := Color(0.92, 0.3, 0.15)
const DOUGH := Color(0.93, 0.85, 0.68)
const FIZZ := Color(0.6, 0.92, 0.82)
const REED := Color(0.55, 0.75, 0.4)
const SUGAR := Color(1.0, 0.85, 0.92)
const LILY := Color(0.98, 0.65, 0.8)
const LILY_PAD := Color(0.35, 0.65, 0.4)
const BEAN := Color(0.55, 0.38, 0.26)
const MINT := Color(0.65, 0.92, 0.85)
const COCOA := Color(0.42, 0.27, 0.2)
const BOWL := Color(0.62, 0.45, 0.3)
const GOLD_ROOT := Color(0.98, 0.8, 0.25)
const RAIN_PETAL := Color(0.55, 0.6, 0.98)
const GOURD := Color(0.98, 0.6, 0.75)
const PEA := Color(0.6, 0.88, 0.4)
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
		"pepperpod":
			return PEPPER
		"doughroot":
			return DOUGH
		"fizzcap":
			return FIZZ
		"sugarreed":
			return SUGAR
		"boglily":
			return LILY
		"mudbean":
			return BEAN
		"frostmint":
			return MINT
		"cocoaburr":
			return COCOA
		"goldroot":
			return GOLD_ROOT
		"rainbloom":
			return RAIN_PETAL
		"gigglegourd":
			return GOURD
		"twinpea":
			return PEA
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
		"pepperpod":
			# A little bush with long red pods hanging from it.
			Build.sphere(root, 0.5, BUSH, Vector3(0.0, 0.7, 0.0), Vector3(1.0, 0.8, 1.0))
			Build.cylinder(root, 0.06, 0.08, 0.5, BUSH.darkened(0.2), Vector3(0.0, 0.25, 0.0))
			for i in 4:
				var angle := TAU * i / 4.0 + 0.3
				var pod := Build.sphere(root, 0.12, PEPPER, Vector3(cos(angle) * 0.5, 0.5, sin(angle) * 0.5), Vector3(0.8, 2.2, 0.8), 0.25, 8)
				pod.rotation.z = 0.3 * cos(angle)
		"doughroot":
			# A fat pale root, half out of the soil, with a tuft of leaves on top.
			Build.sphere(root, 0.5, DOUGH, Vector3(0.0, 0.3, 0.0), Vector3(1.0, 0.9, 1.0), 0.0, 10)
			Build.sphere(root, 0.3, DOUGH.darkened(0.06), Vector3(0.35, 0.2, 0.2), Vector3.ONE, 0.0, 8)
			Build.sphere(root, 0.26, DOUGH.darkened(0.06), Vector3(-0.3, 0.18, -0.25), Vector3.ONE, 0.0, 8)
			for i in 3:
				var leaf := Build.sphere(root, 0.3, BUSH.lightened(0.1), Vector3(0.0, 0.95, 0.0), Vector3(0.25, 1.3, 0.6), 0.0, 8)
				leaf.rotation = Vector3(0.5, TAU * i / 3.0, 0.0)
		"fizzcap":
			# Pale green mushrooms with bubbles floating up off them.
			for i in 3:
				var angle := TAU * i / 3.0
				var base := Vector3(cos(angle) * 0.35, 0.0, sin(angle) * 0.35)
				var size := 0.8 + 0.25 * i
				Build.cylinder(root, 0.07 * size, 0.1 * size, 0.5 * size, STEM, base + Vector3(0.0, 0.25 * size, 0.0))
				Build.sphere(root, 0.32 * size, FIZZ, base + Vector3(0.0, 0.52 * size, 0.0), Vector3(1.0, 0.55, 1.0), 0.4, 10)
				Build.sphere(root, 0.07, Color(1.0, 1.0, 1.0), base + Vector3(0.1, 0.85 * size, 0.0), Vector3.ONE, 0.6, 6)
				Build.sphere(root, 0.05, Color(1.0, 1.0, 1.0), base + Vector3(-0.08, 1.05 * size, 0.06), Vector3.ONE, 0.6, 6)
		"sugarreed":
			# Tall thin reeds with fluffy pink tops.
			for i in 5:
				var angle := TAU * i / 5.0
				var base := Vector3(cos(angle) * 0.3, 0.0, sin(angle) * 0.3)
				var tall := 1.3 + 0.25 * (i % 3)
				Build.cylinder(root, 0.035, 0.05, tall, REED, base + Vector3(0.0, tall * 0.5, 0.0))
				Build.sphere(root, 0.12, SUGAR, base + Vector3(0.0, tall + 0.1, 0.0), Vector3(1.0, 2.0, 1.0), 0.3, 8)
		"boglily":
			# A wide lily pad with one big pink flower.
			Build.sphere(root, 1.0, LILY_PAD, Vector3(0.0, 0.08, 0.0), Vector3(1.0, 0.06, 1.0), 0.0, 12)
			for i in 6:
				var petal := Build.sphere(root, 0.4, LILY, Vector3(0.0, 0.45, 0.0), Vector3(0.45, 0.9, 0.2), 0.2, 8)
				petal.rotation = Vector3(0.6, TAU * i / 6.0, 0.0)
			Build.sphere(root, 0.2, Color(1.0, 0.9, 0.4), Vector3(0.0, 0.5, 0.0), Vector3.ONE, 0.4, 8)
		"mudbean":
			# A low sprawling bush with fat brown pods.
			Build.sphere(root, 0.6, BUSH.darkened(0.1), Vector3(0.0, 0.4, 0.0), Vector3(1.2, 0.7, 1.2))
			for i in 6:
				var angle := TAU * i / 6.0
				var pod := Build.sphere(root, 0.13, BEAN, Vector3(cos(angle) * 0.6, 0.35, sin(angle) * 0.6), Vector3(0.8, 0.8, 2.2), 0.0, 8)
				pod.rotation.y = -angle
		"frostmint":
			# Pale, pointed, frosty leaves in a tuft.
			for i in 7:
				var leaf := Build.sphere(root, 0.4, MINT if i % 2 == 0 else MINT.darkened(0.15), Vector3(0.0, 0.5, 0.0), Vector3(0.28, 1.3, 0.5), 0.15, 8)
				leaf.rotation = Vector3(0.45, TAU * i / 7.0, 0.0)
			Build.sphere(root, 0.1, Color(1.0, 1.0, 1.0), Vector3(0.0, 1.05, 0.0), Vector3.ONE, 0.5, 6)
		"cocoaburr":
			# A small tree with prickly brown burrs.
			Build.cylinder(root, 0.08, 0.12, 1.0, Color(0.45, 0.33, 0.25), Vector3(0.0, 0.5, 0.0))
			Build.sphere(root, 0.6, BUSH.darkened(0.15), Vector3(0.0, 1.25, 0.0), Vector3(1.0, 0.8, 1.0))
			for i in 5:
				var angle := TAU * i / 5.0
				var spot := Vector3(cos(angle) * 0.55, 1.0 + 0.2 * (i % 2), sin(angle) * 0.55)
				Build.sphere(root, 0.16, COCOA, spot, Vector3.ONE, 0.0, 6)
				Build.cylinder(root, 0.0, 0.05, 0.2, COCOA.darkened(0.2), spot + Vector3(0.0, 0.2, 0.0))
		"goldroot":
			# A fat golden root pushing out of the soil under a crown of leaves.
			Build.cylinder(root, 0.42, 0.2, 0.7, GOLD_ROOT, Vector3(0.0, 0.3, 0.0), 0.35)
			Build.sphere(root, 0.42, GOLD_ROOT, Vector3(0.0, 0.65, 0.0), Vector3(1.0, 0.5, 1.0), 0.35, 10)
			for i in 5:
				var leaf := Build.sphere(root, 0.4, BUSH, Vector3(0.0, 1.1, 0.0), Vector3(0.25, 1.4, 0.5), 0.0, 8)
				leaf.rotation = Vector3(0.6, TAU * i / 5.0, 0.0)
		"rainbloom":
			# A tall stem with a drooping blue flower like an umbrella, and a drip.
			Build.cylinder(root, 0.05, 0.07, 1.3, STEM, Vector3(0.0, 0.65, 0.0))
			Build.sphere(root, 0.6, RAIN_PETAL, Vector3(0.0, 1.35, 0.0), Vector3(1.0, 0.45, 1.0), 0.2, 10)
			Build.sphere(root, 0.5, RAIN_PETAL.lightened(0.3), Vector3(0.0, 1.27, 0.0), Vector3(1.0, 0.3, 1.0), 0.2, 10)
			Build.sphere(root, 0.09, Color(0.85, 0.95, 1.0), Vector3(0.5, 1.05, 0.0), Vector3(1.0, 1.5, 1.0), 0.5, 6)
		"gigglegourd":
			# A wobbly pink gourd with a daft face.
			Build.sphere(root, 0.55, GOURD, Vector3(0.0, 0.45, 0.0), Vector3(1.0, 0.8, 1.0), 0.1, 10)
			Build.sphere(root, 0.35, GOURD.lightened(0.15), Vector3(0.0, 0.95, 0.0), Vector3.ONE, 0.1, 10)
			Build.cylinder(root, 0.03, 0.05, 0.25, STEM, Vector3(0.1, 1.35, 0.0))
			for side in [-1.0, 1.0]:
				Build.sphere(root, 0.06, Color(0.2, 0.17, 0.17), Vector3(0.13 * side, 1.02, -0.3), Vector3.ONE, 0.0, 6)
			Build.sphere(root, 0.14, Color(0.2, 0.17, 0.17), Vector3(0.0, 0.85, -0.3), Vector3(1.3, 0.5, 0.4), 0.0, 6)
		"twinpea":
			# A climbing stalk with pods hanging in pairs.
			Build.cylinder(root, 0.04, 0.06, 1.5, STEM, Vector3(0.0, 0.75, 0.0))
			for i in 3:
				var high := 0.5 + 0.4 * i
				for side in [-1.0, 1.0]:
					var pod := Build.sphere(root, 0.16, PEA, Vector3(0.22 * side, high, 0.0), Vector3(0.6, 1.7, 0.6), 0.1, 8)
					pod.rotation.z = 0.5 * side
				Build.sphere(root, 0.18, BUSH, Vector3(0.0, high + 0.2, 0.0), Vector3(1.6, 0.3, 0.8), 0.0, 6)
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
		"goldroot":
			Build.cylinder(root, 0.2, 0.06, 0.4, GOLD_ROOT, Vector3.ZERO, 0.4)
			Build.sphere(root, 0.1, BUSH, Vector3(0.0, 0.24, 0.0), Vector3(1.0, 1.5, 1.0), 0.0, 6)
		"rainbloom":
			Build.sphere(root, 0.24, RAIN_PETAL, Vector3.ZERO, Vector3(1.0, 0.45, 1.0), 0.25, 8)
			Build.sphere(root, 0.08, Color(0.85, 0.95, 1.0), Vector3(0.0, 0.1, 0.0), Vector3.ONE, 0.5, 6)
		"gigglegourd":
			Build.sphere(root, 0.22, GOURD, Vector3.ZERO, Vector3(1.0, 0.8, 1.0), 0.1, 8)
			Build.sphere(root, 0.14, GOURD.lightened(0.15), Vector3(0.0, 0.2, 0.0), Vector3.ONE, 0.1, 8)
		"twinpea":
			for side in [-1.0, 1.0]:
				var pod := Build.sphere(root, 0.12, PEA, Vector3(0.09 * side, 0.0, 0.0), Vector3(0.6, 1.8, 0.6), 0.1, 8)
				pod.rotation.z = 0.4 * side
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
		"pepperpod":
			Build.sphere(root, 0.12, PEPPER, Vector3.ZERO, Vector3(2.2, 0.8, 0.8), 0.25, 8)
			Build.sphere(root, 0.05, BUSH, Vector3(0.26, 0.02, 0.0), Vector3.ONE, 0.0, 6)
		"doughroot":
			Build.sphere(root, 0.22, DOUGH, Vector3.ZERO, Vector3(1.0, 0.8, 1.0), 0.0, 8)
			Build.sphere(root, 0.12, DOUGH.darkened(0.06), Vector3(0.16, 0.0, 0.08), Vector3.ONE, 0.0, 6)
		"fizzcap":
			Build.cylinder(root, 0.05, 0.07, 0.2, STEM, Vector3(0.0, -0.05, 0.0))
			Build.sphere(root, 0.2, FIZZ, Vector3(0.0, 0.08, 0.0), Vector3(1.0, 0.55, 1.0), 0.4, 8)
		"sugarreed":
			Build.cylinder(root, 0.04, 0.04, 0.45, REED, Vector3.ZERO).rotation.z = PI * 0.5
			Build.sphere(root, 0.09, SUGAR, Vector3(0.26, 0.0, 0.0), Vector3(2.0, 1.0, 1.0), 0.3, 6)
		"boglily":
			for i in 5:
				var petal := Build.sphere(root, 0.16, LILY, Vector3.ZERO, Vector3(0.45, 0.9, 0.2), 0.2, 6)
				petal.rotation = Vector3(0.7, TAU * i / 5.0, 0.0)
			Build.sphere(root, 0.08, Color(1.0, 0.9, 0.4), Vector3(0.0, 0.03, 0.0), Vector3.ONE, 0.4, 6)
		"mudbean":
			Build.sphere(root, 0.12, BEAN, Vector3.ZERO, Vector3(2.2, 0.8, 0.8), 0.0, 8)
		"frostmint":
			Build.sphere(root, 0.2, MINT, Vector3.ZERO, Vector3(0.5, 0.25, 1.2), 0.15, 8)
			Build.sphere(root, 0.16, MINT.darkened(0.15), Vector3(0.08, 0.05, 0.0), Vector3(1.2, 0.25, 0.5), 0.15, 8)
		"cocoaburr":
			Build.sphere(root, 0.18, COCOA, Vector3.ZERO, Vector3.ONE, 0.0, 6)
			Build.cylinder(root, 0.0, 0.05, 0.18, COCOA.darkened(0.2), Vector3(0.0, 0.2, 0.0))
	return root

static func _mushroom(parent: Node, pos: Vector3, size: float) -> void:
	Build.cylinder(parent, 0.09 * size, 0.12 * size, 0.5 * size, STEM, pos + Vector3(0.0, 0.25 * size, 0.0))
	Build.sphere(parent, 0.34 * size, GLOWCAP, pos + Vector3(0.0, 0.5 * size, 0.0),
		Vector3(1.0, 0.6, 1.0), 0.6, 10)
