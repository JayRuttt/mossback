class_name Build
## Little helper functions for making simple shapes in code.
## The whole game is built from spheres, boxes and cylinders, so no art files are needed.

static var _materials := {}

## Returns a plain coloured material. Materials are shared, so asking twice for the
## same colour is cheap.
static func mat(color: Color, glow: float = 0.0) -> StandardMaterial3D:
	var key := "%s|%.2f" % [color.to_html(), glow]
	if _materials.has(key):
		return _materials[key]
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = 0.9
	if glow > 0.0:
		m.emission_enabled = true
		m.emission = color
		m.emission_energy_multiplier = glow
	_materials[key] = m
	return m

static func sphere(parent: Node, radius: float, color: Color, pos := Vector3.ZERO,
		stretch := Vector3.ONE, glow: float = 0.0, detail: int = 12) -> MeshInstance3D:
	var mesh := SphereMesh.new()
	mesh.radius = radius
	mesh.height = radius * 2.0
	mesh.radial_segments = detail
	mesh.rings = maxi(4, detail / 2)
	return _add(parent, mesh, color, pos, stretch, glow)

static func box(parent: Node, size: Vector3, color: Color, pos := Vector3.ZERO,
		glow: float = 0.0) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	return _add(parent, mesh, color, pos, Vector3.ONE, glow)

static func cylinder(parent: Node, top_radius: float, bottom_radius: float, height: float,
		color: Color, pos := Vector3.ZERO, glow: float = 0.0) -> MeshInstance3D:
	var mesh := CylinderMesh.new()
	mesh.top_radius = top_radius
	mesh.bottom_radius = bottom_radius
	mesh.height = height
	mesh.radial_segments = 12
	mesh.rings = 1
	return _add(parent, mesh, color, pos, Vector3.ONE, glow)

static func label(parent: Node, text: String, pos: Vector3, font_size: int = 48,
		color := Color.WHITE, billboard: bool = true) -> Label3D:
	var l := Label3D.new()
	l.text = text
	l.font_size = font_size
	l.pixel_size = 0.01
	l.outline_size = 12
	l.modulate = color
	l.outline_modulate = Color(0.15, 0.12, 0.1)
	if billboard:
		l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.position = pos
	parent.add_child(l)
	return l

static func _add(parent: Node, mesh: Mesh, color: Color, pos: Vector3, stretch: Vector3,
		glow: float) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat(color, glow)
	mi.position = pos
	mi.scale = stretch
	parent.add_child(mi)
	return mi
