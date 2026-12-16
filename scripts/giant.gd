extends Node3D
## The sleeping giant: the ground you walk on, plus its sleepy stone head.
## The body is built from the maths in giant_shape.gd. The head is made of
## boulders (see rocks.gd), with real plant models growing in its mossy hair.
## Nothing here is a real animation: breathing, chewing, snoring and the face
## changing with its mood are all faked by moving and squashing shapes in code.

const HALF_X := 48      # The terrain grid covers -48..48 metres across
const HALF_Z := 80      # and -80..80 metres along the giant.

const STONE := Color(0.62, 0.6, 0.56)
const STONE_DARK := Color(0.46, 0.45, 0.44)
const STONE_WARM := Color(0.66, 0.6, 0.5)       # sandy bands in the rock
const CRACK := Color(0.3, 0.29, 0.3)
const LICHEN := Color(0.78, 0.76, 0.5)
const MOSS := Color(0.36, 0.56, 0.26)
const MOSS_LIGHT := Color(0.52, 0.7, 0.32)
const GRASS := Color(0.37, 0.56, 0.29)
const SKIN := Color(0.68, 0.66, 0.61)           # the face is a slightly paler stone
const CHEEK_SHAPE := Vector3(1.0, 0.8, 0.28)    # a rosy cheek is a flattened ball

var size: float = 1.0          ## Current size of the giant (1.0 at the start).
var mouth_wants_open := false   ## Set by main.gd when someone brings food.

var _terrain: MeshInstance3D
var _terrain_shape: HeightMapShape3D
var _head: Node3D
var _head_collision: CollisionShape3D
var _jaw: Node3D
var _eyelid_left: Node3D
var _eyelid_right: Node3D
var _eyeball: Node3D
var _talk: Label3D
var _brows: Array = []
var _cheeks: Array = []
var _ears: Array = []
var _lip: Array = []            # the pieces of the top lip, which curl into a smile
var _lashes: Array = []         # the pieces of the two closed eyes
var _bubble: MeshInstance3D     # the snot bubble that swells as it snores
var _bubble_size := 0.0
var _bubble_tween: Tween
var _ear_twitch := 0.0
var _ear_timer := 6.0
var _life: Node3D               # grass, rocks and bushes growing on the body
var _toes: Array = []
var _body: StaticBody3D
var _mood_shown := 0.5
var _roll := 0.0            # 0 to 1 while the giant is rocking in a roll
var _dream: Node3D          # the thought bubble that shows what it is craving
var _dream_food: Node3D
var _snore_player: AudioStreamPlayer3D
var _noise := FastNoiseLite.new()

var _time := 0.0
var _chew_time_left := 0.0
var _mouth_open := 0.0
var _snore_timer := 3.0
var _stir := 0.0               # 0..1 while the giant is stirring in a cutscene
var _talk_time_left := 0.0
var _hair_tip: MeshInstance3D
var _hiccup := 0.0             # 1 at the moment of a hiccup, fading to 0


func _ready() -> void:
	_noise.seed = 11
	_noise.frequency = 0.09
	_make_terrain_nodes()
	_make_head()


## Builds (or rebuilds) the whole giant at the given size.
func build(new_size: float) -> void:
	size = new_size
	_rebuild_terrain()
	_head.position = Vector3(0.0, 0.0, GiantShape.HEAD_CENTER.z * size)
	_head.scale = Vector3.ONE * size
	_head_collision.position = GiantShape.HEAD_CENTER * size
	(_head_collision.shape as SphereShape3D).radius = GiantShape.HEAD_RADIUS * size


## Grows the giant, with the visible part swelling up over `seconds`.
func grow_to(new_size: float, seconds: float) -> void:
	var old_size := size
	build(new_size)
	var ratio := old_size / new_size
	_terrain.scale = Vector3.ONE * ratio
	_head.scale = Vector3.ONE * old_size
	_head.position.z = GiantShape.HEAD_CENTER.z * old_size
	var tween := create_tween().set_parallel(true)
	tween.set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	tween.tween_property(_terrain, "scale", Vector3.ONE, seconds)
	tween.tween_property(_head, "scale", Vector3.ONE * new_size, seconds)
	tween.tween_property(_head, "position:z", GiantShape.HEAD_CENTER.z * new_size, seconds)


func surface_height(x: float, z: float) -> float:
	return GiantShape.height(x, z, size)

func mouth_position() -> Vector3:
	return GiantShape.MOUTH * size

func feed_spot() -> Vector3:
	return GiantShape.FEED_SPOT * size

func feed_radius() -> float:
	return GiantShape.FEED_RADIUS * size


## Chomp chomp.
func chew(bites: int) -> void:
	_chew_time_left = maxf(_chew_time_left, 0.32 * bites)


## The giant mumbles in its sleep. The words float above its head.
func sleep_talk(text: String, seconds: float = 5.0) -> void:
	_talk.text = text
	_talk.visible = true
	_talk_time_left = seconds
	_talk.modulate.a = 1.0
	Sfx.play("mumble", -4.0, 0.2)


## A hungry grumble: the head shudders and the giant mutters.
func belly_rumble() -> void:
	Sfx.play("rumble", -10.0, 0.05)
	sleep_talk("...hungry...", 5.0)
	var tween := create_tween()
	tween.tween_property(self, "_stir", 0.35, 0.3)
	tween.tween_interval(0.9)
	tween.tween_property(self, "_stir", 0.0, 0.4)


## Ah... ah... CHOO! The head rears back for `windup` seconds, then snaps forward.
func sneeze(windup: float) -> void:
	sleep_talk("...ah... ah...", windup + 0.2)
	var tween := create_tween()
	tween.tween_property(self, "_stir", 1.6, windup).set_trans(Tween.TRANS_SINE)
	tween.tween_callback(_sneeze_blast)
	tween.tween_property(self, "_stir", 0.0, 0.5)


func _sneeze_blast() -> void:
	Sfx.play("sneeze", -4.0, 0.05)
	sleep_talk("...CHOO!", 3.0)
	_hiccup = 1.0


func tickle_spot() -> Vector3:
	return GiantShape.TICKLE_SPOT * size


func tickle_radius() -> float:
	return GiantShape.TICKLE_RADIUS * maxf(1.0, size * 0.9)


## Hic! The whole head jumps.
func hiccup() -> void:
	Sfx.play("hiccup", -5.0, 0.06)
	sleep_talk("...hic!...", 3.0)
	_hiccup = 1.0


## Shows a thought bubble above the head with the food it is dreaming of.
## It is big enough to read from the garden on its back. Pass "" to hide it.
func show_craving(plant_id: String) -> void:
	if _dream_food:
		_dream_food.queue_free()
		_dream_food = null
	_dream.visible = plant_id != ""
	if plant_id != "":
		_dream_food = PlantVisuals.make_item(plant_id)
		_dream_food.scale = Vector3.ONE * 7.0
		_dream_food.position = Vector3(0.0, 17.0, 0.0)
		_dream.add_child(_dream_food)


## Used by the growth cutscene: the head lifts, shakes, and one eye peeks open.
## The big roll: the whole giant rocks from side to side and settles again.
func roll(seconds: float) -> void:
	var tween := create_tween()
	tween.tween_property(self, "_roll", 1.0, seconds * 0.3).set_trans(Tween.TRANS_SINE)
	tween.tween_interval(seconds * 0.4)
	tween.tween_property(self, "_roll", 0.0, seconds * 0.3).set_trans(Tween.TRANS_SINE)
	tween.tween_callback(func(): rotation.z = 0.0)


## The ending: both eyes open and stay open.
func wake_up() -> void:
	_eyeball.visible = true
	_eyelid_right.visible = false
	_eyelid_left.visible = false
	var left := Node3D.new()
	left.position = Vector3(-3.3, 7.5, -6.5)
	_head.add_child(left)
	Build.sphere(left, 1.1, Color(0.97, 0.95, 0.85), Vector3.ZERO, Vector3(1.0, 0.8, 0.6))
	Build.sphere(left, 0.5, Color(0.2, 0.17, 0.17), Vector3(-0.1, -0.1, -0.5), Vector3(1.0, 1.0, 0.5))
	_snore_timer = 9999.0
	_snore_player.stop()


## The ending: the giant gets two stubby legs and tips up onto them. `upright`
## goes from 0 (lying down) to 1 (standing).
func add_legs() -> void:
	for side in [-1.0, 1.0]:
		var leg := Build.cylinder(self, 4.6 * size, 5.4 * size, 14.0 * size, STONE_DARK,
			Vector3(7.5 * side, 3.0, 31.0) * size)
		leg.rotation_degrees.x = 90.0
		Build.sphere(leg, 6.0 * size, STONE, Vector3(0.0, -7.0, -1.5) * size, Vector3(1.0, 0.6, 1.3))


func stand(upright: float) -> void:
	rotation.x = deg_to_rad(76.0) * upright
	position.y = 38.0 * size * sin(rotation.x)


func stir(seconds: float) -> void:
	var tween := create_tween()
	tween.tween_property(self, "_stir", 1.0, seconds * 0.35).set_trans(Tween.TRANS_SINE)
	tween.tween_callback(func(): _eyeball.visible = true; _eyelid_right.visible = false)
	tween.tween_interval(seconds * 0.4)
	tween.tween_callback(func(): _eyeball.visible = false; _eyelid_right.visible = true)
	tween.tween_property(self, "_stir", 0.0, seconds * 0.25).set_trans(Tween.TRANS_SINE)


func _process(delta: float) -> void:
	_time += delta

	if _roll > 0.0:
		rotation.z = deg_to_rad(5.0) * _roll * sin(_time * 2.6)

	# Breathing: the head gently swells and sinks.
	var breath := sin(_time * 1.1)
	var head_scale := size * (1.0 + 0.012 * breath)
	if not _is_growing():
		_head.scale = Vector3(size, head_scale, size)

	# Stirring: lift and wobble the head.
	_hiccup = maxf(0.0, _hiccup - delta * 2.2)
	_head.rotation.x = deg_to_rad(7.0) * _stir + deg_to_rad(9.0) * _hiccup * _hiccup
	_head.rotation.z = deg_to_rad(3.0) * _stir * sin(_time * 14.0)

	# The jaw: open when food is coming, flapping when chewing.
	var target := 0.0
	if _chew_time_left > 0.0:
		_chew_time_left -= delta
		target = absf(sin(_time * 10.0))
		if fmod(_time * 10.0, PI) < delta * 10.0:
			Sfx.play("chew", -3.0, 0.2)
	elif mouth_wants_open:
		target = 1.0
	else:
		target = 0.12 + 0.08 * breath   # slack-jawed snoozing
	_mouth_open = lerpf(_mouth_open, target, minf(1.0, delta * 12.0))
	_jaw.position.y = 1.45 - 1.0 * _mouth_open

	# Mood: happy cheeks glow big and rosy, a grumpy giant frowns.
	_mood_shown = lerpf(_mood_shown, Game.contentment, minf(1.0, delta * 2.0))
	for i in _brows.size():
		var side := -1.0 if i == 0 else 1.0
		var frown := lerpf(-16.0, 12.0, _mood_shown)   # degrees: negative tilts inward
		_brows[i].rotation_degrees.z = frown * side
		_brows[i].position.y = lerpf(9.2, 9.75, _mood_shown)
		# Cheeks puff in turn while it chews.
		var puff := 1.0
		if _chew_time_left > 0.0:
			puff = 1.0 + 0.3 * absf(sin(_time * 10.0 + i * PI * 0.5))
		_cheeks[i].scale = CHEEK_SHAPE * lerpf(0.6, 1.15, _mood_shown) * puff
		# Now and then an ear flicks, as if a fly landed on it.
		_ears[i].rotation.y = side * 0.3 * _ear_twitch * sin(_time * 34.0)
	_show_mood(_mood_shown)
	_ear_twitch = maxf(0.0, _ear_twitch - delta * 1.4)
	_ear_timer -= delta
	if _ear_timer <= 0.0:
		_ear_timer = randf_range(6.0, 14.0)
		_ear_twitch = 1.0

	# The snore bubble wobbles at the nostril. It hides while the giant eats.
	_bubble.visible = _bubble_size > 0.02 and _chew_time_left <= 0.0 and _stir <= 0.0
	if _bubble.visible:
		var wobble := 1.0 + 0.04 * sin(_time * 9.0)
		_bubble.scale = Vector3(wobble, 2.0 - wobble, wobble) * _bubble_size
		_bubble.position = Vector3(-0.6, 4.4 - 0.55 * _bubble_size, -9.1 - 0.7 * _bubble_size)

	# The tip of the nose hair twitches so it catches the eye.
	if _hair_tip:
		_hair_tip.scale = Vector3.ONE * (1.0 + 0.15 * sin(_time * 4.0))

	# The dream bubble bobs and turns so you can spot it from anywhere.
	if _dream_food:
		_dream_food.position.y = 17.0 + sin(_time * 1.5) * 0.4
		_dream_food.rotation.y = _time * 0.8

	# Snoring: a Z drifts up from the nose every few seconds.
	_snore_timer -= delta
	if _snore_timer <= 0.0 and _chew_time_left <= 0.0 and _stir <= 0.0:
		_snore_timer = randf_range(Balance.SNORE_GAP_MIN, Balance.SNORE_GAP_MAX)
		_snore_player.play()
		_spawn_z()
		_blow_bubble()

	# Sleep-talk bubble fades away.
	if _talk.visible:
		_talk_time_left -= delta
		_talk.modulate.a = clampf(_talk_time_left, 0.0, 1.0)
		if _talk_time_left <= 0.0:
			_talk.visible = false


## A bubble swells out of the nose as the giant breathes out, sinks back a little
## as it breathes in, swells again, and pops.
func _blow_bubble() -> void:
	if _bubble_tween:
		_bubble_tween.kill()
	_bubble_size = 0.0
	_bubble_tween = create_tween()
	_bubble_tween.tween_property(self, "_bubble_size", 1.1, 2.2).set_trans(Tween.TRANS_SINE)
	_bubble_tween.tween_property(self, "_bubble_size", 0.7, 1.2).set_trans(Tween.TRANS_SINE)
	_bubble_tween.tween_property(self, "_bubble_size", 1.3, 1.1).set_trans(Tween.TRANS_SINE)
	_bubble_tween.tween_callback(_pop_bubble)


func _pop_bubble() -> void:
	if _bubble.visible:
		Effects.burst(self, _bubble.global_position, Effects.WATER, 10, 4.0 * size, 0.3 * size)
	_bubble_size = 0.0


func _is_growing() -> bool:
	return not is_equal_approx(_terrain.scale.x, 1.0)


func _spawn_z() -> void:
	for i in 3:
		var z := Build.label(self, "Z", _head.position + Vector3(1.5, 6.5, -9.0) * size,
			int(90 + i * 40), Color(1.0, 1.0, 1.0, 0.0))
		z.pixel_size = 0.02 * size
		var drift := Vector3(2.0 + i * 1.5, 5.0 + i * 2.5, -1.0) * size
		var tween := z.create_tween()
		tween.tween_interval(i * 0.45)
		tween.tween_property(z, "modulate:a", 0.9, 0.3)
		tween.parallel().tween_property(z, "position", z.position + drift, 3.0)
		tween.tween_property(z, "modulate:a", 0.0, 0.6)
		tween.tween_callback(z.queue_free)


# ------------------------------------------------------------------- terrain --

func _make_terrain_nodes() -> void:
	_terrain = MeshInstance3D.new()
	_terrain.name = "Terrain"
	_terrain.material_override = Rocks.material()
	add_child(_terrain)
	# Whatever grows on the giant rides on the terrain, so it swells with it.
	_life = Node3D.new()
	_life.name = "Life"
	_terrain.add_child(_life)

	var body := StaticBody3D.new()
	body.name = "TerrainBody"
	add_child(body)
	_body = body
	_terrain_shape = HeightMapShape3D.new()
	var collision := CollisionShape3D.new()
	collision.shape = _terrain_shape
	body.add_child(collision)

	# Flat ground that goes on forever, for when you wander off the map.
	var ground := CollisionShape3D.new()
	ground.shape = WorldBoundaryShape3D.new()
	body.add_child(ground)

	# The head is a solid ball you can climb over.
	_head_collision = CollisionShape3D.new()
	_head_collision.shape = SphereShape3D.new()
	body.add_child(_head_collision)


func _rebuild_terrain() -> void:
	var width := HALF_X * 2 + 1
	var depth := HALF_Z * 2 + 1

	# 1. Measure the giant's height at every metre.
	var heights := PackedFloat32Array()
	heights.resize(width * depth)
	for iz in depth:
		for ix in width:
			heights[iz * width + ix] = GiantShape.height(ix - HALF_X, iz - HALF_Z, size)

	# 2. The invisible floor you walk on.
	_terrain_shape.map_width = width
	_terrain_shape.map_depth = depth
	_terrain_shape.map_data = heights

	# 3. The visible rock, two triangles per square metre, coloured by hand. Steep
	# faces are roughed up so they look craggy. That is only for show: the floor
	# you walk on (step 2) stays smooth.
	var shown := PackedVector3Array()
	shown.resize(width * depth)
	for iz in depth:
		for ix in width:
			var h := heights[iz * width + ix]
			var point := Vector3(ix - HALF_X, h, iz - HALF_Z)
			if h > 0.0 and ix > 0 and iz > 0 and ix < width - 1 and iz < depth - 1:
				var rise_x := absf(heights[iz * width + ix + 1] - heights[iz * width + ix - 1]) * 0.5
				var rise_z := absf(heights[(iz + 1) * width + ix] - heights[(iz - 1) * width + ix]) * 0.5
				var steep := smoothstep(0.7, 1.8, maxf(rise_x, rise_z))
				if steep > 0.0:
					var u := point.x / size * 5.0
					var v := point.z / size * 5.0
					point.y += _noise.get_noise_2d(u, v + 200.0) * 0.7 * steep
					point.x += _noise.get_noise_2d(u + 90.0, v) * 0.45 * steep
					point.z += _noise.get_noise_2d(u, v - 90.0) * 0.45 * steep
			shown[iz * width + ix] = point
	var vertices := PackedVector3Array()
	var normals := PackedVector3Array()
	var colors := PackedColorArray()
	for iz in depth - 1:
		for ix in width - 1:
			var h00 := heights[iz * width + ix]
			var h10 := heights[iz * width + ix + 1]
			var h01 := heights[(iz + 1) * width + ix]
			var h11 := heights[(iz + 1) * width + ix + 1]
			if h00 <= 0.0 and h10 <= 0.0 and h01 <= 0.0 and h11 <= 0.0:
				continue  # Flat ground: the big grass plane covers it.
			var p00 := shown[iz * width + ix]
			var p10 := shown[iz * width + ix + 1]
			var p01 := shown[(iz + 1) * width + ix]
			var p11 := shown[(iz + 1) * width + ix + 1]
			_add_triangle(vertices, normals, colors, p00, p10, p01)
			_add_triangle(vertices, normals, colors, p10, p11, p01)

	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_COLOR] = colors
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	_terrain.mesh = mesh
	_terrain.scale = Vector3.ONE
	_grow_life()
	_make_toes()


## Grass, flowers, mossy rocks, bushes and the odd small tree growing on the giant:
## it has been asleep for a very long time. The more it has grown, the more there is.
## None of it gets in your way. You walk straight through it.
func _grow_life() -> void:
	for child in _life.get_children():
		child.queue_free()
	var random := RandomNumberGenerator.new()
	random.seed = 31
	# Places that must stay clear: soil patches, the nest, the chute and so on.
	var keep_clear: Array = []
	for i in Game.TOTAL_TILES:
		var tile := GiantShape.tile_position(i, 1.0)
		keep_clear.append([Vector2(tile.x, tile.z), 2.4])
	for spot: Vector3 in [GiantShape.NEST_SPOT, GiantShape.CHUTE_TOP, GiantShape.SNEEZE_LANDING, GiantShape.SPAWN_SPOT]:
		keep_clear.append([Vector2(spot.x, spot.z), 3.5])
	for spot: Vector3 in GiantShape.CHUTE_PATH:
		keep_clear.append([Vector2(spot.x, spot.z), 2.5])
	for key: String in GiantShape.PERCH_SPOTS:
		var perch: Vector3 = GiantShape.PERCH_SPOTS[key]
		keep_clear.append([Vector2(perch.x, perch.z), 2.5])
	keep_clear.append([Vector2(GiantShape.HEAD_CENTER.x, GiantShape.HEAD_CENTER.z), GiantShape.HEAD_RADIUS + 1.0])
	var chance := 0.4 + 0.12 * Game.stage
	var petals := [Color(1.0, 0.85, 0.3), Color(1.0, 0.6, 0.7), Color(0.95, 0.95, 1.0), Color(0.7, 0.6, 1.0)]
	for i in 420:
		# Every roll of the dice is made first, so the same things stay in the same
		# places as the giant grows and more are added.
		var x := random.randf_range(-22.0, 22.0)
		var z := random.randf_range(-49.0, 55.0)
		var roll := random.randf()
		var pick := random.randf()
		var big := random.randf()
		var turn := random.randf() * TAU
		var h := GiantShape.base_height(x, z)
		if h < 0.5 or roll > chance:
			continue
		var blocked := false
		for clear: Array in keep_clear:
			if Vector2(x, z).distance_to(clear[0]) < clear[1]:
				blocked = true
				break
		if blocked:
			continue
		var rise := maxf(absf(GiantShape.base_height(x + 0.5, z) - GiantShape.base_height(x - 0.5, z)),
			absf(GiantShape.base_height(x, z + 0.5) - GiantShape.base_height(x, z - 0.5)))
		var spot := Vector3(x, h, z) * size
		var petal: Color = petals[i % 4]
		if rise > 0.8:
			# A steep face: mossy rocks jut out of it.
			Models.place(_life, "nature/Rock_Moss_%d.glb" % [2, 3, 5, 6][int(pick * 4.0) % 4],
				spot - Vector3(0.0, 0.35, 0.0), lerpf(0.9, 1.5, big), turn)
		elif absf(x) < 13.5 and z > -13.0 and z < 24.0:
			# The garden on its back: only low things, so nothing hides the soil.
			if pick < 0.6:
				Models.place(_life, "nature/Grass_Short.glb", spot, lerpf(0.8, 1.3, big), turn)
			else:
				Models.place(_life, "nature/Flowers.glb", spot, lerpf(0.7, 1.1, big), turn,
					{"Cyan": petal, "Yellow": Color(1.0, 0.8, 0.3)})
		elif pick < 0.4:
			Models.place(_life, "nature/%s.glb" % ["Grass", "Grass_2", "Grass_Short"][i % 3], spot, lerpf(0.9, 1.5, big), turn)
		elif pick < 0.62:
			Models.place(_life, "nature/Flowers.glb", spot, lerpf(0.8, 1.4, big), turn,
				{"Cyan": petal, "Yellow": Color(1.0, 0.8, 0.3)})
		elif pick < 0.8:
			Models.place(_life, "nature/Bush_%d.glb" % (1 + i % 2), spot, lerpf(0.8, 1.4, big), turn)
		elif pick < 0.92 or z < 27.0:
			Models.place(_life, "nature/Rock_Moss_%d.glb" % [2, 3, 5, 6][i % 4], spot - Vector3(0.0, 0.1, 0.0), lerpf(0.7, 1.4, big), turn)
		else:
			# A small tree, only on the legs, where nobody needs to see past it.
			Models.place(_life, "nature/%s_%d.glb" % [["CommonTree", "BirchTree"][i % 2], 1 + i % 5], spot,
				lerpf(0.9, 1.4, big), turn)


## Ten stone toes at the ends of the legs. You can climb on them.
func _make_toes() -> void:
	for toe: Node in _toes:
		toe.queue_free()
	_toes.clear()
	for side: float in [-1.0, 1.0]:
		for k in 5:
			# The big toe is on the inside, and the toes get smaller going out.
			var radius: float = [1.45, 1.1, 1.0, 0.9, 0.75][k] * size
			var spot := Vector3((8.0 - 2.9 + k * 1.55) * side, 0.55, 53.4 - k * 0.3) * size
			var toe := Rocks.boulder(_terrain, radius, STONE, spot, Vector3(1.0, 0.8, 1.15), 40 + k + int(side) * 7, 0.06, 0.3)
			_toes.append(toe)
			var shape := CollisionShape3D.new()
			var ball := SphereShape3D.new()
			ball.radius = radius * 0.9
			shape.shape = ball
			shape.position = spot
			_body.add_child(shape)
			_toes.append(shape)


func _add_triangle(vertices: PackedVector3Array, normals: PackedVector3Array,
		colors: PackedColorArray, a: Vector3, b: Vector3, c: Vector3) -> void:
	var normal := (c - a).cross(b - a).normalized()
	var color := _rock_color((a + b + c) / 3.0, normal)
	for point in [a, b, c]:
		vertices.append(point)
		normals.append(normal)
		colors.append(color)


## Picks the colour for one triangle of the giant's skin: grey stone with sandy
## bands on the steep faces, dark cracks, specks of lichen, and moss on the flat
## tops. The more the giant has grown, the more moss it has.
func _rock_color(center: Vector3, normal: Vector3) -> Color:
	# Sample the noise in "size 1" space so the pattern grows with the giant.
	var u := center.x / size
	var v := center.z / size
	var patchy := _noise.get_noise_2d(u * 3.0, v * 3.0)      # -1..1 small blotches
	var broad := _noise.get_noise_2d(u * 0.6 + 50.0, v * 0.6)  # -1..1 big areas
	var color := STONE.lerp(STONE_DARK, clampf(0.5 + patchy * 0.7, 0.0, 1.0) * 0.6)
	# Steep faces are darker, with bands of sandier rock like the layers in a cliff.
	var steep := 1.0 - smoothstep(0.5, 0.9, normal.y)
	var layer := sin(center.y / size * 3.6 + broad * 4.0 + patchy)
	color = color.lerp(STONE_WARM, steep * smoothstep(0.1, 0.8, layer) * 0.7)
	color = color.darkened(steep * 0.2)
	# Thin dark cracks wander over the stone.
	var crack := absf(_noise.get_noise_2d(u * 1.7 + 300.0, v * 1.7 - 120.0))
	color = color.lerp(CRACK, (1.0 - smoothstep(0.0, 0.05, crack)) * 0.35)
	# Pale specks of lichen.
	var speck := _noise.get_noise_2d(u * 11.0 - 70.0, v * 11.0 + 40.0)
	color = color.lerp(LICHEN, smoothstep(0.4, 0.6, speck) * 0.25)
	# Moss likes flat places. Each growth stage lets it spread further.
	var moss_amount := 0.18 + 0.14 * Game.stage
	var flatness := smoothstep(0.75, 0.97, normal.y)
	var moss := smoothstep(0.5 - moss_amount, 0.75 - moss_amount, broad * 0.5 + patchy * 0.25 + 0.25)
	color = color.lerp(MOSS.lerp(MOSS_LIGHT, clampf(0.5 + patchy, 0.0, 1.0)), moss * flatness * 0.85)
	# Where the giant meets the ground, fade into grass.
	color = color.lerp(GRASS, 1.0 - smoothstep(0.0, 0.5 * size, center.y))
	return color


# ---------------------------------------------------------------------- head --

func _make_head() -> void:
	# Everything in here is placed for a size-1 giant, with the neck at the origin.
	# The whole head is then scaled up as the giant grows. The face looks toward -Z.
	_head = Node3D.new()
	_head.name = "Head"
	add_child(_head)
	var dark := Color(0.2, 0.17, 0.17)

	# The head itself: one huge craggy boulder with moss creeping over the top.
	Rocks.boulder(_head, 8.0, SKIN, Vector3(0.0, 5.0, 0.0), Vector3(1.03, 0.96, 1.0), 1, 0.035, 0.0, 3)
	# Mossy hair, with a few real plants that have taken root in it.
	Rocks.boulder(_head, 6.6, MOSS, Vector3(0.0, 8.6, 1.6), Vector3(1.12, 0.66, 1.12), 2, 0.07, 0.0, 3)
	var random := RandomNumberGenerator.new()
	random.seed = 8
	for k in 9:
		var angle := TAU * k / 9.0 + 0.4
		var edge := Vector3(sin(angle) * 6.9, 8.9 + random.randf() * 0.8, 1.6 + cos(angle) * 6.9)
		if edge.z < -3.6:
			continue    # keep the forehead clear
		Rocks.boulder(_head, 1.5 + random.randf() * 0.9, MOSS.lerp(MOSS_LIGHT, random.randf()), edge,
			Vector3(1.0, 0.7, 1.0), 10 + k, 0.12, 0.0, 1)
	for k in 8:
		var angle := random.randf() * TAU
		var far := random.randf_range(0.5, 4.6)
		var spot := _on_hair(sin(angle) * far, 1.6 + cos(angle) * far)
		if k < 3:
			Models.place(_head, "nature/Bush_%d.glb" % (1 + k % 2), spot, random.randf_range(1.3, 1.9), angle)
		elif k < 6:
			Models.place(_head, "nature/Flowers.glb", spot, random.randf_range(1.6, 2.2), angle,
				{"Cyan": [Color(1.0, 0.85, 0.3), Color(1.0, 0.6, 0.7), Color(0.95, 0.95, 1.0)][k % 3], "Yellow": Color(1.0, 0.8, 0.3)})
		else:
			Models.place(_head, "nature/Grass.glb", spot, 2.0, angle)
	# One little tree sticks up like a tuft of hair.
	Models.place(_head, "nature/CommonTree_3.glb", _on_hair(-1.6, 2.6), 1.3, 0.7)

	for side: float in [-1.0, 1.0]:
		# A heavy stone brow, with a bushy mossy eyebrow on it that shows the mood.
		var ridge := Rocks.boulder(_head, 1.5, SKIN.darkened(0.1), _on_face(25.0 * side, 8.85, 0.0),
			Vector3(1.9, 0.6, 0.9), 20 + int(side), 0.08, 0.0, 2)
		ridge.rotation_degrees = Vector3(0.0, -25.0 * side, 5.0 * side)
		var brow := Rocks.boulder(_head, 1.0, MOSS, _on_face(25.0 * side, 9.45, 0.55),
			Vector3(2.0, 0.55, 0.8), 22 + int(side), 0.14, 0.0, 1)
		brow.rotation_degrees = Vector3(0.0, -25.0 * side, 8.0 * side)
		_brows.append(brow)
		# Ears
		var ear := Node3D.new()
		ear.position = Vector3(8.0 * side, 5.2, 0.5)
		_head.add_child(ear)
		Rocks.boulder(ear, 2.0, SKIN.darkened(0.06), Vector3.ZERO, Vector3(0.5, 1.0, 0.85), 24 + int(side), 0.08, 0.25, 2)
		Rocks.boulder(ear, 1.1, SKIN.darkened(0.3), Vector3(0.45 * side, -0.1, -0.5), Vector3(0.4, 0.9, 0.6), 26, 0.05, 0.0, 1)
		_ears.append(ear)
		# Rosy cheeks, which puff out when it chews.
		var cheek := Build.sphere(_head, 1.0, Color(0.8, 0.5, 0.46), _on_face(44.0 * side, 4.9, 0.12), CHEEK_SHAPE)
		cheek.rotation_degrees.y = -44.0 * side
		_cheeks.append(cheek)
		# A tuft of mossy beard under each corner of the mouth.
		for k in 3:
			Rocks.boulder(_head, 1.1 - k * 0.2, MOSS.lerp(MOSS_LIGHT, k * 0.3),
				Vector3((5.6 - k * 0.5) * side, 1.2 - k * 0.45, -5.4 - k * 0.3), Vector3(1.0, 1.2, 0.9), 30 + k, 0.14, 0.0, 1)

	# Closed eyes. Each is a stone eyelid with a dark line of lashes that bends
	# with the mood: flat when grumpy, a gentle sleepy curve, a happy arch.
	_eyelid_left = _make_closed_eye(-1.0)
	_eyelid_right = _make_closed_eye(1.0)
	# One eye that peeks open when the giant stirs.
	_eyeball = Node3D.new()
	_eyeball.position = Vector3(3.3, 7.5, -6.5)
	_eyeball.visible = false
	_head.add_child(_eyeball)
	Build.sphere(_eyeball, 1.1, Color(0.97, 0.95, 0.85), Vector3.ZERO, Vector3(1.0, 0.8, 0.6))
	Build.sphere(_eyeball, 0.5, dark, Vector3(0.1, -0.1, -0.5), Vector3(1.0, 1.0, 0.5))

	# A big lumpy nose with two nostrils.
	Rocks.boulder(_head, 1.0, SKIN.darkened(0.03), Vector3(0.0, 7.0, -7.5), Vector3(0.9, 1.7, 0.8), 31, 0.07, 0.0, 1)
	Rocks.boulder(_head, 1.75, SKIN.darkened(0.07), Vector3(0.0, 5.5, -8.0), Vector3(1.05, 1.0, 1.05), 32, 0.07, 0.0, 2)
	for side: float in [-1.0, 1.0]:
		Rocks.boulder(_head, 0.85, SKIN.darkened(0.1), Vector3(1.25 * side, 5.0, -7.9), Vector3(1.0, 0.85, 1.0), 33, 0.07, 0.0, 1)
		Build.sphere(_head, 0.3, dark, Vector3(0.55 * side, 4.45, -9.0), Vector3(1.0, 0.7, 0.8), 0.0, 8)
	# A bubble swells out of one nostril with every snore, then pops.
	_bubble = MeshInstance3D.new()
	var bubble_ball := SphereMesh.new()
	bubble_ball.radius = 1.0
	bubble_ball.height = 2.0
	_bubble.mesh = bubble_ball
	var bubble_look := StandardMaterial3D.new()
	bubble_look.albedo_color = Color(0.75, 0.92, 1.0, 0.42)
	bubble_look.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	bubble_look.roughness = 0.1
	bubble_look.metallic_specular = 1.0
	_bubble.material_override = bubble_look
	_bubble.visible = false
	_head.add_child(_bubble)
	# One long nose hair that droops to the ground beside the mouth. Tug it for a sneeze.
	var hair := Color(0.93, 0.92, 0.84)
	var hair_from := Vector3(0.7, 4.6, -8.6)
	var hair_to := Vector3(3.5, 0.35, -10.5)
	for k in 14:
		var along := k / 13.0
		var spot := hair_from.lerp(hair_to, along)
		spot.y = lerpf(hair_from.y, hair_to.y, pow(along, 0.6))   # droops quickly, then trails
		Build.sphere(_head, 0.16, hair, spot, Vector3(1.0, 1.6, 1.0), 0.0, 6)
	_hair_tip = Build.sphere(_head, 0.45, hair.lightened(0.3), hair_to, Vector3.ONE, 0.25, 10)
	var hair_sign := Build.label(_head, "Tug me", hair_to + Vector3(0.0, 1.9, 0.0), 64, Color(1.0, 0.95, 0.8))
	hair_sign.pixel_size = 0.008
	# The mouth: a dark cave, two big front teeth, a top lip made of stones that curl
	# into a smile or a frown, and a jaw that drops open.
	Build.sphere(_head, 1.0, Color(0.16, 0.08, 0.09), Vector3(0.0, 2.6, -7.1), Vector3(4.3, 1.9, 1.3), 0.0, 16)
	for side: float in [-1.0, 1.0]:
		var tooth := Build.box(_head, Vector3(0.95, 1.0, 0.5), Color(0.93, 0.9, 0.8), Vector3(0.6 * side, 3.1, -8.3))
		tooth.rotation_degrees.z = 3.0 * side
	for k in 7:
		var along := k / 3.0 - 1.0     # -1 at one corner of the mouth, 1 at the other
		var piece := Rocks.boulder(_head, 0.85, SKIN.darkened(0.05), _on_face(along * 31.0, 3.95, 0.3),
			Vector3(1.15, 0.62, 0.9), 50 + k, 0.08, 0.0, 1)
		piece.rotation_degrees.y = -along * 31.0
		piece.set_meta("along", along)
		_lip.append(piece)
	_jaw = Node3D.new()
	_jaw.position = Vector3(0.0, 1.45, -7.0)
	_head.add_child(_jaw)
	Rocks.boulder(_jaw, 1.0, SKIN.darkened(0.1), Vector3.ZERO, Vector3(4.9, 1.1, 1.9), 60, 0.05, 0.0, 2)
	Build.sphere(_jaw, 1.0, Color(0.85, 0.45, 0.48), Vector3(0.0, 0.75, -0.2), Vector3(2.7, 0.45, 1.3), 0.0, 12)   # tongue
	for side: float in [-1.0, 1.0]:
		Build.box(_jaw, Vector3(0.7, 0.7, 0.45), Color(0.93, 0.9, 0.8), Vector3(2.5 * side, 1.0, -1.0))

	# The dream bubble: a trail of puffs leading up to the food it craves.
	_dream = Node3D.new()
	_dream.visible = false
	_head.add_child(_dream)
	Build.sphere(_dream, 0.45, Color.WHITE, Vector3(1.6, 13.3, 0.0), Vector3.ONE, 0.3)
	Build.sphere(_dream, 0.7, Color.WHITE, Vector3(1.0, 14.5, 0.0), Vector3.ONE, 0.3)

	# Sleep-talk words float above the head.
	_talk = Build.label(_head, "", Vector3(0.0, 20.5, 0.0), 160, Color(1.0, 0.98, 0.9))
	_talk.pixel_size = 0.016
	_talk.visible = false
	_talk.no_depth_test = true

	_snore_player = AudioStreamPlayer3D.new()
	_snore_player.stream = Sfx.stream("snore")
	_snore_player.position = Vector3(0.0, 4.0, -8.0)
	_snore_player.unit_size = 10.0
	_snore_player.max_distance = 120.0
	_snore_player.volume_db = Balance.SNORE_VOLUME_DB + Settings.snore_db()
	Settings.changed.connect(func(): _snore_player.volume_db = Balance.SNORE_VOLUME_DB + Settings.snore_db())
	_head.add_child(_snore_player)


## A spot on the front of the head. `turn` is how many degrees round from the nose
## (minus is the giant's right, plus its left), `up` is the height, and `out` lifts
## the spot off the stone.
func _on_face(turn: float, up: float, out: float) -> Vector3:
	var reach := sqrt(maxf(1.0, 64.0 - (up - 5.0) * (up - 5.0))) + out
	return Vector3(sin(deg_to_rad(turn)) * reach, up, -cos(deg_to_rad(turn)) * reach)


## A spot on top of the mossy hair.
func _on_hair(x: float, z: float) -> Vector3:
	var inside := 6.6 * 6.6 - (x / 1.12) * (x / 1.12) - ((z - 1.6) / 1.12) * ((z - 1.6) / 1.12)
	return Vector3(x, 8.6 + 0.66 * sqrt(maxf(0.0, inside)) - 0.15, z)


## One closed eye: a stone eyelid and a line of dark lashes made of five pieces.
func _make_closed_eye(side: float) -> Node3D:
	var eye := Node3D.new()
	eye.position = _on_face(26.0 * side, 7.25, -0.1)
	eye.rotation_degrees.y = -26.0 * side
	_head.add_child(eye)
	Rocks.boulder(eye, 1.5, SKIN.lightened(0.14), Vector3(0.0, 0.2, 0.25), Vector3(1.0, 0.75, 0.45), 70 + int(side), 0.04, 0.0, 2)
	for k in 5:
		var along := k / 2.0 - 1.0
		var lash := Build.box(eye, Vector3(0.68, 0.36, 0.3), Color(0.17, 0.14, 0.15), Vector3(along * 1.15, 0.0, -0.46))
		lash.set_meta("along", along)
		lash.set_meta("side", side)
		_lashes.append(lash)
	return eye


## Bends the mouth and the closed eyes to show the mood. `mood` runs from 0 (grumpy)
## to 1 (blissful).
func _show_mood(mood: float) -> void:
	# The top lip: the corners drop for a frown and lift for a smile.
	var smile := lerpf(-0.9, 1.0, mood)
	for piece: Node3D in _lip:
		var along: float = piece.get_meta("along")
		piece.position.y = 3.95 + smile * 0.75 * (along * along - 0.35)
		piece.rotation_degrees.z = -smile * 16.0 * along
	# The eyes: flat and slanted when grumpy, a sleepy dip in the middle, and a happy
	# arch when it is blissful.
	var arch := lerpf(-0.25, 0.4, smoothstep(0.35, 1.0, mood))
	var slant := lerpf(12.0, 0.0, smoothstep(0.0, 0.45, mood))
	for lash: Node3D in _lashes:
		var along: float = lash.get_meta("along")
		var side: float = lash.get_meta("side")
		lash.position.y = arch * (0.5 - along * along) - slant * 0.02 * along * side
		lash.rotation_degrees.z = -arch * 38.0 * along - slant * side
