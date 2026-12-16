class_name GiantShape
## The shape of the giant's body, as a pure maths function.
## Give it a spot on the map (x, z) and it tells you how high the giant is there.
## The terrain you walk on, the plants and the beetles all use this one function,
## so when the giant grows everything stays lined up.
##
## The giant lies on its belly. Its head points toward -Z and its feet toward +Z.
## All numbers are for a giant at size 1.0.

const TORSO_CENTER_Z := 4.0
const TORSO_HALF_WIDTH := 15.0
const TORSO_HALF_LENGTH := 22.0
const TORSO_HEIGHT := 9.0

const HEAD_CENTER := Vector3(0.0, 5.0, -31.0)
const HEAD_RADIUS := 8.0
## Where food flies to.
const MOUTH := Vector3(0.0, 2.7, -38.6)
## Where you stand to feed, and how close you need to be.
const FEED_SPOT := Vector3(0.0, 0.0, -44.0)
const FEED_RADIUS := 7.0
const STALL_SPOT := Vector3(8.5, 0.0, -53.0)
## The middle of the Beard Forest, on the ground to one side of the mouth.
const BEARD_CENTER := Vector3(-9.0, 0.0, -53.0)
## The village notice board and the spots where huts get built, near the stall.
const VILLAGE_BOARD := Vector3(15.5, 0.0, -55.5)
const VILLAGE_HUTS := [
	Vector3(20.5, 0.0, -51.5), Vector3(22.0, 0.0, -59.5), Vector3(15.0, 0.0, -63.0),
	Vector3(27.5, 0.0, -55.0), Vector3(28.0, 0.0, -63.5), Vector3(21.0, 0.0, -67.0),
]
## The middle of the Belly Wetland, on the ground beside the giant's right side.
const BELLY_CENTER := Vector3(24.0, 0.0, 4.0)
const SPAWN_SPOT := Vector3(1.5, 0.0, 5.0)
## The beetle nest, on the giant's back behind the garden.
const NEST_SPOT := Vector3(0.0, 0.0, 17.5)
## The top of the vine chute, on the back near the neck, and the corners of its way
## down round the side of the head. A height of -1 means "on the giant's surface".
const CHUTE_TOP := Vector3(11.5, 0.0, -5.0)
const CHUTE_PATH := [
	Vector3(12.0, -1.0, -12.0),
	Vector3(12.5, -1.0, -18.0),
	Vector3(12.0, 8.5, -25.0),
	Vector3(10.5, 6.5, -32.0),
	Vector3(7.0, 4.6, -38.0),
	Vector3(2.8, 3.3, -40.0),
]
## Where each region's seed bird perch stands.
const PERCH_SPOTS := {
	"back": Vector3(10.5, 0.0, 15.5),
	"beard": Vector3(-9.0, 0.0, -47.5),
	"belly": Vector3(24.0, 0.0, -3.5),
}
## Where the nose hair touches the ground, and where a sneeze lands you.
const TICKLE_SPOT := Vector3(3.5, 0.0, -41.5)
const TICKLE_RADIUS := 2.4
## Where a vine belt drops food into the mouth.
const BELT_MOUTH_SPOT := Vector3(-1.5, 2.4, -40.5)
## The cooking pot, on the ground between the mouth and the Beard Forest.
const POT_SPOT := Vector3(-10.5, 0.0, -45.0)
const SNEEZE_LANDING := Vector3(0.0, 0.0, 2.0)

## Height of the giant at (x, z) for a giant of size s.
static func height(x: float, z: float, s: float) -> float:
	return base_height(x / s, z / s) * s

static func base_height(x: float, z: float) -> float:
	var h := 0.0
	# Torso: a big rounded slab with a nearly flat top to garden on.
	var tx := x / TORSO_HALF_WIDTH
	var tz := (z - TORSO_CENTER_Z) / TORSO_HALF_LENGTH
	var d := tx * tx * tx * tx + tz * tz * tz * tz
	if d < 1.0:
		h = TORSO_HEIGHT * pow(1.0 - d, 0.25)
	var p := Vector2(x, z)
	for side in [-1.0, 1.0]:
		# Shoulder
		h = maxf(h, _bump(p, Vector2(11.0 * side, -16.0), 7.5, 8.0))
		# Arm: shoulder to elbow to hand. These are the ramps down to the mouth.
		h = maxf(h, _ridge(p, Vector2(11.0 * side, -16.0), Vector2(17.0 * side, -30.0), 7.5, 4.2, 3.8))
		h = maxf(h, _ridge(p, Vector2(17.0 * side, -30.0), Vector2(9.5 * side, -44.0), 4.2, 0.7, 3.8))
		h = maxf(h, _bump(p, Vector2(9.5 * side, -44.5), 4.2, 1.2))
		# Leg: hip to knee to foot.
		h = maxf(h, _ridge(p, Vector2(7.0 * side, 22.0), Vector2(9.0 * side, 36.0), 6.5, 4.0, 4.2))
		h = maxf(h, _ridge(p, Vector2(9.0 * side, 36.0), Vector2(8.0 * side, 50.0), 4.0, 1.2, 4.2))
	# Neck: rises up to the back of the head, so the brave can walk over the top.
	h = maxf(h, _ridge(p, Vector2(0.0, -14.0), Vector2(0.0, -27.0), 7.5, 11.6, 6.0))
	return h

## A round hill.
static func _bump(p: Vector2, center: Vector2, radius: float, top: float) -> float:
	var d := p.distance_to(center) / radius
	if d >= 1.0:
		return 0.0
	return top * (1.0 - d * d)

## A long rounded ridge between two points, sloping from height_a to height_b.
static func _ridge(p: Vector2, a: Vector2, b: Vector2, height_a: float, height_b: float,
		half_width: float) -> float:
	var ab := b - a
	var t := clampf((p - a).dot(ab) / ab.length_squared(), 0.0, 1.0)
	var d := p.distance_to(a + ab * t) / half_width
	if d >= 1.0:
		return 0.0
	return lerpf(height_a, height_b, t) * (1.0 - d * d)

## Where soil patch number `index` sits, for a giant of size s.
## Patches 0-17 are the Spine Meadow (three rows of six).
## Patches 18-29 are the Heart Plains (two rows of six, closer to the shoulders).
## Patches 30-37 are the Beard Forest (two rows of four, on the ground by the chin).
static func tile_position(index: int, s: float) -> Vector3:
	if index >= Balance.BELLY_START:
		var belly_index := index - Balance.BELLY_START
		var wx := (BELLY_CENTER.x - 4.5 + (belly_index % 4) * 3.0) * s
		var wz := (BELLY_CENTER.z - 4.0 + (belly_index / 4) * 4.0) * s
		return Vector3(wx, height(wx, wz, s) + 0.06, wz)
	if index >= Balance.BEARD_START:
		var beard_index := index - Balance.BEARD_START
		var bx := (BEARD_CENTER.x - 4.5 + (beard_index % 4) * 3.0) * s
		var bz := (BEARD_CENTER.z - 2.0 + (beard_index / 4) * 4.0) * s
		return Vector3(bx, height(bx, bz, s) + 0.06, bz)
	var column := index % 6
	var row := index / 6
	var x := -7.5 + column * 3.0
	var z := 4.0 + row * 4.0
	if index >= Balance.HEART_PLAINS_START:
		z = -4.0 - (row - 3) * 4.0
	x *= s
	z *= s
	return Vector3(x, height(x, z, s) + 0.06, z)

## Turns a size-1 point on the ground into a real spot standing on the giant.
## Where the cooking pot stands. It may sit on the edge of the giant's arm, so it
## rests on whatever is there.
static func pot_position(s: float) -> Vector3:
	var place := POT_SPOT * s
	place.y = maxf(0.0, height(place.x, place.z, s))
	return place


static func on_surface(point: Vector3, s: float) -> Vector3:
	var x := point.x * s
	var z := point.z * s
	return Vector3(x, height(x, z, s), z)
