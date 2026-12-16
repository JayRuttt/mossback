class_name Rocks
## Makes craggy boulders in code. The giant's head, nose, ears and toes are all
## boulders, so the whole giant looks like it was carved from the same stone.
##
## A boulder starts as a ball made of flat triangles. Every corner is then pushed
## in or out a little, so no two boulders are the same.

const MOSS := Color(0.36, 0.56, 0.26)
const MOSS_LIGHT := Color(0.52, 0.7, 0.32)

static var _balls := {}                # the plain ball for each level of detail
static var _noise: FastNoiseLite
static var _material: StandardMaterial3D


## Adds a boulder to `parent`.
## rough: how lumpy, from 0 (a smooth ball) to about 0.2 (very craggy).
## moss: how much of the top is mossy, from 0 (none) to 1 (nearly all).
## detail: 1 is chunky (80 flat faces), 2 is the usual, 3 is for something huge.
static func boulder(parent: Node, radius: float, color: Color, pos := Vector3.ZERO,
		stretch := Vector3.ONE, number: int = 0, rough: float = 0.08, moss: float = 0.0,
		detail: int = 2) -> MeshInstance3D:
	var ball: Dictionary = _ball(detail)
	var points: PackedVector3Array = ball["points"]
	var faces: PackedInt32Array = ball["faces"]
	var noise := _get_noise()
	var offset := Vector3(number * 7.3, number * 3.1, number * 5.7)

	# Push every corner in or out.
	var moved := PackedVector3Array()
	moved.resize(points.size())
	for i in points.size():
		var direction := points[i]
		var lump := noise.get_noise_3dv(direction * 28.0 + offset) * 0.7 \
			+ noise.get_noise_3dv(direction * 70.0 - offset) * 0.3
		moved[i] = direction * (1.0 + rough * lump * 2.0) * radius * stretch

	var vertices := PackedVector3Array()
	var normals := PackedVector3Array()
	var colors := PackedColorArray()
	for f in range(0, faces.size(), 3):
		var a := moved[faces[f]]
		var b := moved[faces[f + 1]]
		var c := moved[faces[f + 2]]
		# Make sure the triangle faces outwards, whichever way round it was listed.
		var normal := (b - a).cross(c - a).normalized()
		if normal.dot(a + b + c) < 0.0:
			normal = -normal
			var swap := b
			b = c
			c = swap
		var middle := (points[faces[f]] + points[faces[f + 1]] + points[faces[f + 2]]) / 3.0
		var patchy := noise.get_noise_3dv(middle * 45.0 + offset * 2.0)      # -1 to 1
		var shade := color.lerp(color.darkened(0.22), clampf(0.5 + patchy * 1.4, 0.0, 1.0) * 0.55)
		shade = shade.darkened(maxf(0.0, -normal.y) * 0.25)                  # undersides are darker
		if moss > 0.0:
			var edge := 1.0 - moss
			var mossy := smoothstep(edge, edge + 0.3, normal.y + patchy * 0.2)
			shade = shade.lerp(MOSS.lerp(MOSS_LIGHT, clampf(0.5 + patchy * 1.5, 0.0, 1.0)), mossy)
		for point in [a, c, b]:      # Godot wants the corners clockwise
			vertices.append(point)
			normals.append(normal)
			colors.append(shade)

	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_COLOR] = colors
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = material()
	node.position = pos
	parent.add_child(node)
	return node


## The stone material, shared by every boulder and by the giant's skin. The colour
## comes from each triangle, and a fine grain is laid over the top so the stone does
## not look like plastic up close.
static func material() -> StandardMaterial3D:
	if _material:
		return _material
	_material = StandardMaterial3D.new()
	_material.vertex_color_use_as_albedo = true
	_material.vertex_color_is_srgb = true
	_material.roughness = 1.0
	_material.metallic_specular = 0.1
	var grain := FastNoiseLite.new()
	grain.noise_type = FastNoiseLite.TYPE_CELLULAR
	grain.frequency = 0.035
	grain.fractal_octaves = 3
	grain.seed = 5
	var light_and_dark := Gradient.new()
	light_and_dark.set_color(0, Color(0.74, 0.74, 0.74))
	light_and_dark.set_color(1, Color(1.0, 1.0, 1.0))
	var texture := NoiseTexture2D.new()
	texture.width = 256
	texture.height = 256
	texture.seamless = true
	texture.noise = grain
	texture.color_ramp = light_and_dark
	_material.albedo_texture = texture
	# "Triplanar" lays the grain on from three sides, so it needs no unwrapping.
	_material.uv1_triplanar = true
	_material.uv1_scale = Vector3.ONE * 0.16
	_material.uv1_triplanar_sharpness = 4.0
	return _material


static func _get_noise() -> FastNoiseLite:
	if _noise == null:
		_noise = FastNoiseLite.new()
		_noise.seed = 23
		_noise.frequency = 0.05
	return _noise


## A ball made of triangles (an "icosphere"), kept so it is only worked out once.
static func _ball(detail: int) -> Dictionary:
	if _balls.has(detail):
		return _balls[detail]
	var t := (1.0 + sqrt(5.0)) / 2.0
	var points: Array[Vector3] = [
		Vector3(-1, t, 0), Vector3(1, t, 0), Vector3(-1, -t, 0), Vector3(1, -t, 0),
		Vector3(0, -1, t), Vector3(0, 1, t), Vector3(0, -1, -t), Vector3(0, 1, -t),
		Vector3(t, 0, -1), Vector3(t, 0, 1), Vector3(-t, 0, -1), Vector3(-t, 0, 1),
	]
	for i in points.size():
		points[i] = points[i].normalized()
	var faces: Array[int] = [
		0, 11, 5, 0, 5, 1, 0, 1, 7, 0, 7, 10, 0, 10, 11,
		1, 5, 9, 5, 11, 4, 11, 10, 2, 10, 7, 6, 7, 1, 8,
		3, 9, 4, 3, 4, 2, 3, 2, 6, 3, 6, 8, 3, 8, 9,
		4, 9, 5, 2, 4, 11, 6, 2, 10, 8, 6, 7, 9, 8, 1,
	]
	for level in detail:
		var halves := {}
		var smaller: Array[int] = []
		for f in range(0, faces.size(), 3):
			var a := faces[f]
			var b := faces[f + 1]
			var c := faces[f + 2]
			var ab := _half(points, halves, a, b)
			var bc := _half(points, halves, b, c)
			var ca := _half(points, halves, c, a)
			smaller.append_array([a, ab, ca, b, bc, ab, c, ca, bc, ab, bc, ca])
		faces = smaller
	var ball := {"points": PackedVector3Array(points), "faces": PackedInt32Array(faces)}
	_balls[detail] = ball
	return ball


static func _half(points: Array[Vector3], halves: Dictionary, a: int, b: int) -> int:
	var key := mini(a, b) * 100000 + maxi(a, b)
	if not halves.has(key):
		points.append(((points[a] + points[b]) / 2.0).normalized())
		halves[key] = points.size() - 1
	return halves[key]
