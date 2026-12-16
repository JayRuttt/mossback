extends Node3D
## Shows the soil patches and the plants on them.
## This script only DRAWS the garden. The real data is in Game.tiles, and this
## just looks at it every frame and makes the picture match.

const SOIL_DRY := Color(0.55, 0.4, 0.27)
const SOIL_WET := Color(0.33, 0.24, 0.18)
const SOIL_RICH := Color(0.3, 0.42, 0.2)
const BEARD_TANGLE := Color(0.6, 0.7, 0.5)
const RUBBLE := Color(0.5, 0.5, 0.49)
const MOSS_THIN := Color(0.42, 0.55, 0.32)
const MOSS_THICK := Color(0.34, 0.6, 0.24)
const LIFE_LEVELS := 5      ## How many steps of moss and flowers a patch goes through.

var giant: Node3D

var _patches: Array = []   # One Dictionary of nodes per soil patch.
var _time := 0.0
var _open_count := -1     # how many patches were open when we last built the models


func _ready() -> void:
	rebuild()


## Throws away all patch models and makes them again. Called when the giant grows.
func rebuild() -> void:
	for child in get_children():
		child.queue_free()
	_patches.clear()
	_open_count = Game.unlocked_tiles().size()
	var s: float = giant.size
	for i in Game.TOTAL_TILES:
		var root := Node3D.new()
		root.position = GiantShape.tile_position(i, s)
		add_child(root)
		var patch := {"root": root, "plant_id": "", "plant": null, "soil": null, "pop": 0.0, "marker": null, "bonus": null,
			"life": null, "life_level": -1}
		if Game.is_tile_unlocked(i):
			# Moss and flowers spread out from here the more you garden (see _grow_life).
			var life := Node3D.new()
			root.add_child(life)
			patch["life"] = life
			var soil := Build.cylinder(root, 1.15, 1.25, 0.14, SOIL_DRY)
			soil.material_override = soil.material_override.duplicate()
			patch["soil"] = soil
			# A floating marker over empty soil, shown until you have the hang of it.
			var marker := Build.label(root, "E", Vector3(0.0, 1.6, 0.0), 96, Color(1.0, 0.9, 0.5))
			marker.visible = false
			patch["marker"] = marker
			# Shown while a hiccup has shaken the plant here loose.
			var bonus := Build.label(root, "+%d" % Balance.HICCUP_BONUS, Vector3(0.0, 2.4, 0.0), 110, Color(1.0, 0.85, 0.3))
			bonus.visible = false
			patch["bonus"] = bonus
			# A ring of pebbles so patches are easy to spot.
			for k in 8:
				var angle := TAU * k / 8.0 + i
				Build.sphere(root, 0.14, RUBBLE.lightened(0.25),
					Vector3(cos(angle) * 1.3, 0.05, sin(angle) * 1.3), Vector3(1.0, 0.7, 1.0), 0.0, 6)
		elif Game.is_belly_tile(i):
			pass   # Still hidden under the giant's belly. Nothing to show.
		elif Game.is_beard_tile(i):
			# The uncombed beard: mossy tangles covering the soil.
			for k in 5:
				var angle := TAU * k / 5.0 + i * 0.9
				Build.sphere(root, 0.6 + 0.15 * (k % 2), BEARD_TANGLE.darkened(0.06 * k),
					Vector3(cos(angle) * 0.6, 0.3 + 0.1 * (k % 3), sin(angle) * 0.6), Vector3(1.0, 0.8, 1.0), 0.0, 8)
		elif i < Balance.HEART_PLAINS_START or Game.stage >= 2:
			# Not open yet: a pile of rocks hints that something is under there.
			for k in 4:
				var angle := TAU * k / 4.0 + i * 1.3
				Build.sphere(root, 0.45 + 0.12 * (k % 2), RUBBLE.darkened(0.08 * k),
					Vector3(cos(angle) * 0.5, 0.15, sin(angle) * 0.5), Vector3(1.0, 0.7, 1.0), 0.0, 6)
		_patches.append(patch)


## The node that holds one patch and whatever grows in it.
func patch_root(index: int) -> Node3D:
	return _patches[index]["root"]


func tile_position(index: int) -> Vector3:
	return _patches[index]["root"].position


func _process(delta: float) -> void:
	_time += delta
	# A new region opened (for example the Beard Forest)? Build its soil.
	if Game.unlocked_tiles().size() != _open_count:
		rebuild()
		return
	for i in _patches.size():
		if not Game.is_tile_unlocked(i):
			continue
		var patch: Dictionary = _patches[i]
		var tile: Dictionary = Game.tiles[i]

		# Swap the plant model when the data says a different plant is here.
		if patch["plant_id"] != tile["plant"]:
			if patch["plant"]:
				patch["plant"].queue_free()
				patch["plant"] = null
			patch["plant_id"] = tile["plant"]
			if tile["plant"] != "":
				var plant := PlantVisuals.make_plant(tile["plant"], tile["progress"])
				plant.position.y = 0.07
				plant.rotation.y = i * 1.7
				patch["root"].add_child(plant)
				patch["plant"] = plant
				patch["pop"] = 1.0   # a little "boing" so you can see it was planted

		# Plants go through four growth stages, from a sprout to ripe, with a
		# little "boing" at each new stage. Ripe ones bounce to say "pick me".
		if patch["plant"]:
			var progress: float = tile["progress"]
			if PlantVisuals.set_growth(patch["plant"], progress):
				patch["pop"] = maxf(patch["pop"], 0.6)
			var plant_scale := PlantVisuals.growth_scale(progress)
			patch["pop"] = maxf(0.0, patch["pop"] - delta * 2.5)
			plant_scale *= 1.0 + 0.4 * patch["pop"]
			var squash := 1.0
			if progress >= 1.0:
				squash = 1.0 + 0.07 * sin(_time * 5.0 + i)
			patch["plant"].scale = Vector3(plant_scale / sqrt(squash), plant_scale * squash, plant_scale / sqrt(squash))
			# A thirsty plant in dry soil droops until someone waters it.
			if progress < 1.0 and tile["water"] <= 0.0 and Balance.PLANTS[tile["plant"]].get("thirsty", false):
				patch["plant"].scale = Vector3(plant_scale * 1.15, plant_scale * 0.6, plant_scale * 1.15)
			# Shaken loose by a hiccup: it hops about and leans, begging to be picked.
			if Game.is_tile_loose(i):
				patch["plant"].position.y = 0.07 + 0.45 * absf(sin(_time * 6.0 + i))
				patch["plant"].rotation.z = 0.25 * sin(_time * 9.0 + i)
			else:
				patch["plant"].position.y = 0.07
				patch["plant"].rotation.z = 0.0

		if patch["bonus"]:
			patch["bonus"].visible = tile["plant"] != "" and Game.is_tile_loose(i)
			patch["bonus"].position.y = 2.4 + 0.2 * sin(_time * 5.0 + i)

		if patch["marker"]:
			patch["marker"].visible = tile["plant"] == "" and Game.stats["planted"] < 6
			patch["marker"].position.y = 1.6 + 0.15 * sin(_time * 3.0 + i)

		# Life spreads out from soil you keep gardening: every couple of harvests the
		# moss round the patch creeps further and more grass and flowers come up.
		var level := int(tile["fertility"] * LIFE_LEVELS + 0.001)
		if patch["life"] and level != patch["life_level"]:
			_grow_life(i, patch, level)

		# Soil gets darker when wet and greener as it gets richer.
		if patch["soil"]:
			var color := SOIL_DRY.lerp(SOIL_RICH, tile["fertility"] * 0.7)
			if tile["water"] > 0.0:
				color = color.lerp(SOIL_WET, 0.6)
			patch["soil"].material_override.albedo_color = color



## Builds the moss, grass and flowers round one patch. `level` runs from 0 (bare
## stone) to LIFE_LEVELS (a little meadow that joins up with its neighbours).
func _grow_life(index: int, patch: Dictionary, level: int) -> void:
	var grew: bool = patch["life_level"] >= 0 and level > patch["life_level"]
	patch["life_level"] = level
	var life: Node3D = patch["life"]
	var root: Node3D = patch["root"]
	for child in life.get_children():
		child.queue_free()
	if level <= 0:
		return
	var random := RandomNumberGenerator.new()
	random.seed = 100 + index
	# A skirt of moss that widens as the soil gets richer. (Each one sits at a very
	# slightly different height, so two that overlap do not flicker.)
	var reach := 1.5 + 0.27 * level
	var moss := Rocks.boulder(life, 1.0, MOSS_THIN.lerp(MOSS_THICK, float(level) / LIFE_LEVELS),
		Vector3(0.0, -0.025 + 0.004 * (index % 5), 0.0), Vector3(reach, 0.03, reach), index, 0.11, 0.0, 2)
	moss.rotation.y = index * 1.3
	var petals := [Color(1.0, 0.85, 0.3), Color(1.0, 0.6, 0.7), Color(0.95, 0.95, 1.0), Color(0.7, 0.6, 1.0)]
	for k in level * 2:
		var angle := random.randf() * TAU
		var far := random.randf_range(1.55, 1.75 + 0.2 * level)
		var turn := random.randf() * TAU
		var big := random.randf_range(0.7, 1.1)
		# Stand it on the giant, which is not quite flat.
		var x := root.position.x + cos(angle) * far
		var z := root.position.z + sin(angle) * far
		var spot := Vector3(cos(angle) * far, GiantShape.height(x, z, giant.size) - root.position.y, sin(angle) * far)
		if k % 3 == 1:
			Models.place(life, "nature/Flowers.glb", spot, big, turn, {"Cyan": petals[(index + k) % 4], "Yellow": Color(1.0, 0.8, 0.3)})
		else:
			Models.place(life, "nature/Grass_Short.glb", spot, big * 1.1, turn)
	if grew:
		Effects.burst(self, root.global_position + Vector3(0.0, 0.3, 0.0), Effects.LEAF, 12, 3.0, 0.14)
