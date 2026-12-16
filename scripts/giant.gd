extends Node3D
## The sleeping giant: the ground you walk on, plus its sleepy stone head.
## The body is built from the maths in giant_shape.gd. The head is spheres.
## Nothing here is a real animation: breathing, chewing and snoring are all
## faked by moving and squashing shapes in code.

const HALF_X := 48      # The terrain grid covers -48..48 metres across
const HALF_Z := 80      # and -80..80 metres along the giant.

const STONE := Color(0.6, 0.59, 0.57)
const STONE_DARK := Color(0.47, 0.46, 0.45)
const MOSS := Color(0.42, 0.62, 0.3)
const MOSS_LIGHT := Color(0.56, 0.74, 0.36)
const GRASS := Color(0.37, 0.56, 0.29)

var size: float = 1.0          ## Current size of the giant (1.0 at the start).
var mouth_wants_open := false   ## Set by main.gd when someone brings food.

var _terrain: MeshInstance3D
var _terrain_shape: HeightMapShape3D
var _head: Node3D
var _head_collision: CollisionShape3D
var _jaw: MeshInstance3D
var _eyelid_left: MeshInstance3D
var _eyelid_right: MeshInstance3D
var _eyeball: Node3D
var _talk: Label3D
var _brows: Array = []
var _cheeks: Array = []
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
		_brows[i].position.y = lerpf(8.5, 9.1, _mood_shown)
		_cheeks[i].scale = Vector3(1.0, 0.7, 0.3) * lerpf(0.5, 1.25, _mood_shown)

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

	# Sleep-talk bubble fades away.
	if _talk.visible:
		_talk_time_left -= delta
		_talk.modulate.a = clampf(_talk_time_left, 0.0, 1.0)
		if _talk_time_left <= 0.0:
			_talk.visible = false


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
	var material := StandardMaterial3D.new()
	material.vertex_color_use_as_albedo = true
	material.vertex_color_is_srgb = true
	material.roughness = 1.0
	_terrain.material_override = material
	add_child(_terrain)

	var body := StaticBody3D.new()
	body.name = "TerrainBody"
	add_child(body)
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

	# 3. The visible rock, two triangles per square metre, coloured by hand.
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
			var x := float(ix - HALF_X)
			var z := float(iz - HALF_Z)
			var p00 := Vector3(x, h00, z)
			var p10 := Vector3(x + 1.0, h10, z)
			var p01 := Vector3(x, h01, z + 1.0)
			var p11 := Vector3(x + 1.0, h11, z + 1.0)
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


func _add_triangle(vertices: PackedVector3Array, normals: PackedVector3Array,
		colors: PackedColorArray, a: Vector3, b: Vector3, c: Vector3) -> void:
	var normal := (c - a).cross(b - a).normalized()
	var color := _rock_color((a + b + c) / 3.0, normal)
	for point in [a, b, c]:
		vertices.append(point)
		normals.append(normal)
		colors.append(color)


## Picks the colour for one triangle of the giant's skin: grey stone, with moss
## on the flat tops. The more the giant has grown, the more moss it has.
func _rock_color(center: Vector3, normal: Vector3) -> Color:
	# Sample the noise in "size 1" space so the pattern grows with the giant.
	var u := center.x / size
	var v := center.z / size
	var patchy := _noise.get_noise_2d(u * 3.0, v * 3.0)      # -1..1 small blotches
	var broad := _noise.get_noise_2d(u * 0.6 + 50.0, v * 0.6)  # -1..1 big areas
	var color := STONE.lerp(STONE_DARK, clampf(0.5 + patchy * 0.7, 0.0, 1.0) * 0.6)
	# Steep sides are darker.
	color = color.darkened((1.0 - normal.y) * 0.35)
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
	# The whole head is then scaled up as the giant grows.
	_head = Node3D.new()
	_head.name = "Head"
	add_child(_head)
	var skin := Color(0.66, 0.65, 0.62)
	var dark := Color(0.2, 0.17, 0.17)

	Build.sphere(_head, 8.0, skin, Vector3(0.0, 5.0, 0.0), Vector3(1.0, 0.96, 1.0), 0.0, 32)
	# Mossy hair and eyebrows
	Build.sphere(_head, 6.6, MOSS, Vector3(0.0, 8.6, 1.6), Vector3(1.12, 0.66, 1.12), 0.0, 24)
	Build.sphere(_head, 2.2, MOSS_LIGHT, Vector3(-3.0, 12.6, 0.5), Vector3(1.0, 0.6, 1.0))
	Build.sphere(_head, 1.6, MOSS_LIGHT, Vector3(2.5, 12.9, 2.5), Vector3(1.0, 0.6, 1.0))
	for side in [-1.0, 1.0]:
		var brow := Build.sphere(_head, 1.0, MOSS, Vector3(3.3 * side, 8.9, -6.35), Vector3(1.9, 0.5, 0.7))
		brow.rotation_degrees = Vector3(0.0, -26.0 * side, 8.0 * side)
		_brows.append(brow)
		# Ears
		Build.sphere(_head, 1.9, skin.darkened(0.08), Vector3(7.9 * side, 5.2, 0.5), Vector3(0.45, 1.0, 0.9))
		# Rosy cheeks
		var cheek := Build.sphere(_head, 1.3, Color(0.86, 0.56, 0.52), Vector3(5.0 * side, 3.6, -5.95),
			Vector3(1.0, 0.7, 0.3))
		cheek.rotation_degrees.y = -38.0 * side
		_cheeks.append(cheek)
	# Closed eyes: two dark sleepy lines.
	_eyelid_left = Build.box(_head, Vector3(2.4, 0.28, 0.4), dark, Vector3(-3.3, 7.5, -6.78))
	_eyelid_left.rotation_degrees = Vector3(0.0, 26.0, 6.0)
	_eyelid_right = Build.box(_head, Vector3(2.4, 0.28, 0.4), dark, Vector3(3.3, 7.5, -6.78))
	_eyelid_right.rotation_degrees = Vector3(0.0, -26.0, -6.0)
	# One eye that peeks open when the giant stirs.
	_eyeball = Node3D.new()
	_eyeball.position = Vector3(3.3, 7.5, -6.5)
	_eyeball.visible = false
	_head.add_child(_eyeball)
	Build.sphere(_eyeball, 1.1, Color(0.97, 0.95, 0.85), Vector3.ZERO, Vector3(1.0, 0.8, 0.6))
	Build.sphere(_eyeball, 0.5, dark, Vector3(0.1, -0.1, -0.5), Vector3(1.0, 1.0, 0.5))
	# Nose
	Build.sphere(_head, 1.5, skin.darkened(0.06), Vector3(0.0, 5.5, -7.9), Vector3(1.0, 1.15, 1.0))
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
	# Mouth: a dark cave, an upper lip, and a lower lip that moves.
	Build.sphere(_head, 1.0, Color(0.16, 0.08, 0.09), Vector3(0.0, 2.6, -7.1), Vector3(4.3, 1.9, 1.3), 0.0, 16)
	Build.sphere(_head, 1.0, skin.darkened(0.04), Vector3(0.0, 3.95, -7.55), Vector3(4.7, 0.7, 1.3), 0.0, 16)
	_jaw = Build.sphere(_head, 1.0, skin.darkened(0.1), Vector3(0.0, 1.45, -7.0), Vector3(4.9, 1.1, 1.9), 0.0, 16)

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
