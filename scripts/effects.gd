class_name Effects
## Small one-off puffs of particles: dust when you land, soil when you plant,
## leaves when you pick. Each puff cleans itself up when it is done.

const DUST := Color(0.86, 0.82, 0.7)
const SOIL := Color(0.45, 0.32, 0.22)
const LEAF := Color(0.45, 0.72, 0.35)
const WATER := Color(0.55, 0.78, 1.0)

## Throws `count` little blobs of `color` outwards from `spot`.
## `speed` is how hard they fly out and `lift` is how much of that goes upwards.
static func burst(parent: Node, spot: Vector3, color: Color, count: int = 8,
		speed: float = 2.2, size: float = 0.13, lift: float = 0.5) -> void:
	var puff := CPUParticles3D.new()
	puff.emitting = false     # switched on below, once it is in place
	puff.one_shot = true
	puff.explosiveness = 0.95
	puff.amount = count
	puff.lifetime = 0.5
	puff.direction = Vector3(0.0, lift, 0.0)
	puff.spread = 180.0
	puff.flatness = 1.0 - lift
	puff.initial_velocity_min = speed * 0.5
	puff.initial_velocity_max = speed
	puff.gravity = Vector3(0.0, -6.0 * lift, 0.0)
	puff.damping_min = 3.0
	puff.damping_max = 5.0
	puff.scale_amount_min = 0.6
	puff.scale_amount_max = 1.2
	# Each blob shrinks away to nothing.
	var shrink := Curve.new()
	shrink.add_point(Vector2(0.0, 1.0))
	shrink.add_point(Vector2(1.0, 0.0))
	puff.scale_amount_curve = shrink
	var blob := SphereMesh.new()
	blob.radius = size
	blob.height = size * 2.0
	blob.radial_segments = 6
	blob.rings = 3
	puff.mesh = blob
	puff.material_override = Build.mat(color)
	puff.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(puff)
	puff.global_position = spot
	puff.emitting = true
	puff.get_tree().create_timer(1.2).timeout.connect(puff.queue_free)
