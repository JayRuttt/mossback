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

# ------------------------------------------------------------ plant models --
# The plants are free 3D models by Quaternius (see CREDITS.md). Each model
# comes in four growth stages. We swap some of its colours for our own, so a
# tomato plant can become a Pepperpod and a pumpkin a Sunmelon.

const MODEL_FOLDER := "res://assets/crops/"

## The models come in dull colours. These are our brighter everyday greens and
## browns, used unless a plant asks for its own colour in LOOKS below.
const USUAL_COLORS := {
	"Green": Color(0.47, 0.74, 0.36), "DarkGreen": Color(0.36, 0.6, 0.3),
	"DarkGreen2": Color(0.3, 0.55, 0.3), "LightGreen": Color(0.72, 0.85, 0.45),
	"Green_Tree": Color(0.4, 0.68, 0.34), "DarkGreen_Tree": Color(0.3, 0.56, 0.3),
	"Green_Bush": Color(0.38, 0.64, 0.33), "Green_Grass": Color(0.45, 0.72, 0.38),
	"Wood": Color(0.52, 0.38, 0.28), "Yellow": Color(0.95, 0.82, 0.35),
	"LightOrange": Color(0.95, 0.62, 0.3), "Mushroom1": Color(0.93, 0.9, 0.8),
}

## How each plant looks.
##   model:   the model it is built from (files model_1 to model_4, one per growth stage)
##   count:   how many stand on one patch
##   ring:    how far from the middle of the patch they stand
##   middle:  true puts the first one in the middle, with the rest around it
##   others:  how big the ones around the middle are, compared with it
##   size:    how much bigger or smaller than the model's own size
##   lift:    raises a ripe root vegetable so the root shows above the soil
##   stages:  extra size for each of the four stages, where a model needs evening out
##   colors:  swaps one of the model's colours for ours: [colour, glow]
##   bud:     a colour that stays leaf green until the plant is ripe
##   item:    the model for one picked piece. pieces: how many make one item
const LOOKS := {
	"moss": {"model": "Lettuce", "count": 3, "ring": 0.5, "size": 0.9,
		"colors": {"DarkGreen": [MOSS, 0.0]}, "item": "Lettuce_Crop"},
	"glowcap": {"model": "Mushroom", "count": 3, "ring": 0.5, "size": 2.0,
		"colors": {"Red": [GLOWCAP, 0.6], "Mushroom1": [STEM, 0.0]}, "item": "Mushroom_Crop"},
	"honeybell": {"model": "Orange", "size": 0.6,
		"colors": {"Orange": [HONEY, 0.35]}, "item": "Orange_Crop"},
	"beardberry": {"model": "BushBerries", "size": 0.8,
		"colors": {"Green_Bush": [WHISKER, 0.0], "Berry": [BEARDBERRY, 0.3]},
		"item": "BushBerries_Crop", "pieces": 3},
	"sunmelon": {"model": "Pumpkin", "size": 1.5,
		"colors": {"Orange": [MELON, 0.15]}, "item": "Pumpkin_Crop", "item_size": 0.5},
	"dewcup": {"model": "Flower", "count": 5, "ring": 0.5, "middle": true, "size": 1.5,
		"colors": {"Cyan": [DEW, 0.3]}, "item": "Flowers_Crop"},
	"pipberry": {"model": "BushBerries", "size": 0.85,
		"colors": {"Berry": [PIP, 0.3]}, "item": "BushBerries_Crop", "pieces": 3},
	"humclover": {"model": "Rice", "count": 6, "ring": 0.55, "middle": true, "size": 0.85,
		"colors": {"Green": [CLOVER, 0.0], "LightGreen": [CLOVER_BLOOM, 0.3], "Cyan": [CLOVER_BLOOM, 0.3]},
		"item": "Flowers_Crop"},
	"pepperpod": {"model": "Tomato", "count": 3, "ring": 0.4, "size": 0.8,
		"colors": {"Red": [PEPPER, 0.25]}, "item": "Tomato_Crop", "item_size": 0.36},
	"doughroot": {"model": "Beet", "count": 3, "ring": 0.5, "size": 1.1, "lift": 0.2,
		"colors": {"DarkRed": [DOUGH, 0.0]}, "item": "Beet_Crop"},
	"fizzcap": {"model": "Mushroom", "count": 3, "ring": 0.75, "middle": true, "others": 0.4, "size": 3.2,
		"colors": {"Red": [FIZZ, 0.4], "Mushroom1": [Color(0.97, 0.98, 0.95), 0.0]}, "item": "Mushroom_Crop"},
	"sugarreed": {"model": "Bamboo", "count": 5, "ring": 0.45, "middle": true, "size": 0.62,
		"colors": {"Green": [REED, 0.0], "DarkGreen2": [SUGAR, 0.3]}, "item": "Bamboo_Crop"},
	"boglily": {"model": "Lilypad", "one_file": true, "size": 1.4, "bud": "Pink",
		"colors": {"Green": [LILY_PAD, 0.0], "Pink": [LILY, 0.25], "Cyan": [LILY, 0.25]},
		"item": "Flowers_Crop"},
	"mudbean": {"model": "Corn", "count": 3, "ring": 0.4, "size": 0.72,
		"colors": {"Yellow": [BEAN, 0.0]}, "item": "Corn_Crop"},
	"frostmint": {"model": "Grass", "count": 6, "ring": 0.45, "middle": true, "size": 0.95,
		"colors": {"Green_Grass": [MINT, 0.15], "DarkGreen": [MINT, 0.15]}, "item": "Lettuce_Crop", "item_size": 0.36},
	"cocoaburr": {"model": "PalmTree", "size": 0.55,
		"colors": {"Coconuts": [COCOA, 0.0]}, "item": "PalmTree_Crop", "item_size": 0.36},
	"goldroot": {"model": "Carrot", "count": 3, "ring": 0.45, "size": 1.1, "lift": 0.4, "stages": [0.6, 1.2, 1.2, 1.0],
		"colors": {"LightOrange": [GOLD_ROOT, 0.5]}, "item": "Carrot_Crop", "item_size": 0.5},
	"rainbloom": {"model": "Cactus", "size": 0.95,
		"colors": {"DarkGreen2": [Color(0.32, 0.55, 0.62), 0.0], "Pink": [RAIN_PETAL, 0.4],
			"LightOrange": [Color(0.85, 0.92, 1.0), 0.0]}, "item": "Cactus_Crop"},
	"gigglegourd": {"model": "Watermelon", "size": 1.45,
		"colors": {"Green": [GOURD, 0.1], "DarkGreen2": [Color(0.9, 0.42, 0.6), 0.1]},
		"item": "Watermelon_Crop", "item_size": 0.5},
	"twinpea": {"model": "Wheat", "count": 6, "ring": 0.4, "size": 1.5, "stages": [0.7, 1.0, 1.0, 1.0],
		"colors": {"Yellow": [PEA, 0.2], "Berry": [PEA, 0.2]}, "item": "BushBerries_Crop", "pieces": 2},
}

## Young plants are tiny, so the first two stages are shown a little bigger.
const STAGE_BOOST := [1.25, 1.1, 1.0, 1.0]
## How far through its growing a plant is when each stage starts.
const STAGE_STARTS := [0.0, 0.25, 0.6, 1.0]

static var _scenes := {}        # models we have already loaded
static var _item_fit := {}      # how to shrink each item model to carrying size


## A plant standing on its soil patch. `progress` is how grown it is, 0 to 1.
static func make_plant(plant_id: String, progress: float = 1.0) -> Node3D:
	var root := Node3D.new()
	root.set_meta("plant", plant_id)
	root.set_meta("stage", 0)
	set_growth(root, progress)
	return root


## Which of the four growth stages a plant is in: 1 is a sprout, 4 is ripe.
static func stage_of(progress: float) -> int:
	var stage := 1
	for i in STAGE_STARTS.size():
		if progress >= STAGE_STARTS[i]:
			stage = i + 1
	return stage


## Makes the plant show the right stage for how grown it is. Returns true when
## it has just moved on to a new stage.
static func set_growth(plant: Node3D, progress: float) -> bool:
	var stage := stage_of(progress)
	if plant.get_meta("stage") == stage:
		return false
	var first_time: bool = plant.get_meta("stage") == 0
	plant.set_meta("stage", stage)
	for child in plant.get_children():
		child.free()
	_build_stage(plant, plant.get_meta("plant"), stage)
	return not first_time


## Plants also swell a little between stages, so growing never looks stuck.
static func growth_scale(progress: float) -> float:
	var stage := stage_of(progress)
	if stage >= 4:
		return 1.0
	var from: float = STAGE_STARTS[stage - 1]
	var to: float = STAGE_STARTS[stage]
	return lerpf(0.8, 1.0, (progress - from) / (to - from))


static func _build_stage(root: Node3D, plant_id: String, stage: int) -> void:
	var look: Dictionary = LOOKS.get(plant_id, LOOKS["moss"])
	var count: int = look.get("count", 1)
	var ring: float = look.get("ring", 0.0)
	var middle: bool = look.get("middle", false)
	var size: float = look.get("size", 1.0)
	var file: String = look["model"]
	var colors: Dictionary = look.get("colors", {})
	if look.get("one_file", false):
		# One model for every stage: it just starts small.
		size *= [0.35, 0.6, 0.85, 1.0][stage - 1]
	else:
		file += "_%d" % stage
		size *= STAGE_BOOST[stage - 1] * look.get("stages", [1.0, 1.0, 1.0, 1.0])[stage - 1]
	if look.has("bud") and stage < 4:
		colors = colors.duplicate()
		colors[look["bud"]] = [USUAL_COLORS["Green"], 0.0]
	var lift: float = look.get("lift", 0.0) * [0.0, 0.0, 0.5, 1.0][stage - 1]
	var around := count - 1 if middle else count
	for i in count:
		var model := _model(file, colors)
		var one_size := size
		var spot := Vector3.ZERO
		if count > 1 and not (middle and i == 0):
			var angle := TAU * i / float(around) + 0.6
			spot = Vector3(cos(angle), 0.0, sin(angle)) * ring
			one_size *= look.get("others", [1.0, 0.86, 0.94, 0.8, 0.9][i % 5])
		spot.y = lift * one_size
		model.position = spot
		model.rotation.y = i * 2.4
		model.scale = Vector3.ONE * one_size
		root.add_child(model)


## Loads a model and paints it with our colours.
static func _model(file: String, colors: Dictionary) -> Node3D:
	if not _scenes.has(file):
		_scenes[file] = load(MODEL_FOLDER + file + ".glb")
	var model: Node3D = _scenes[file].instantiate()
	for mesh: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		for surface in mesh.mesh.get_surface_count():
			var original: Material = mesh.mesh.surface_get_material(surface)
			if original == null:
				continue
			# Names can end in ".001" and so on. Only the first part matters.
			var color_name := original.resource_name.get_slice(".", 0)
			if colors.has(color_name):
				mesh.set_surface_override_material(surface, Build.mat(colors[color_name][0], colors[color_name][1]))
			elif USUAL_COLORS.has(color_name):
				mesh.set_surface_override_material(surface, Build.mat(USUAL_COLORS[color_name]))
	return model


## The box a model fits in, measured from its meshes.
static func _bounds(node: Node, xform: Transform3D, box: Array) -> void:
	for child in node.get_children():
		if not child is Node3D:
			continue
		var child_xform: Transform3D = xform * child.transform
		if child is MeshInstance3D:
			var mesh_box: AABB = child_xform * child.get_aabb()
			box[0] = mesh_box if box.size() == 1 and box[0] == null else box[0].merge(mesh_box)
		_bounds(child, child_xform, box)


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
	var look: Dictionary = LOOKS.get(plant_id, LOOKS["moss"])
	var file: String = look["item"]
	var pieces: int = look.get("pieces", 1)
	var want: float = look.get("item_size", 0.42) * (0.62 if pieces > 1 else 1.0)
	for i in pieces:
		var piece := _model(file, look.get("colors", {}))
		if not _item_fit.has(file):
			var box: Array = [null]
			_bounds(piece, Transform3D.IDENTITY, box)
			var measured: AABB = box[0] if box[0] != null else AABB(Vector3.ZERO, Vector3.ONE)
			_item_fit[file] = [measured.get_longest_axis_size(), measured.get_center()]
		# Shrink (or grow) it to carrying size, and centre it.
		var fit: Array = _item_fit[file]
		var item_scale: float = want / maxf(0.01, fit[0])
		piece.scale = Vector3.ONE * item_scale
		piece.position = -fit[1] * item_scale
		if pieces > 1:
			piece.position += Vector3(cos(i * 2.1) * 0.12, 0.04 * i, sin(i * 2.1) * 0.12)
			piece.rotation.y = i * 1.3
		root.add_child(piece)
	return root
