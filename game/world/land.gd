class_name Land
extends RefCounted
## The shape of the ground: how high it is and which way it leans, for everything that stands, walks or
## drives on it. Points are (x, z) in metres. Ask here, never assume y = 0. A town with hills sets `field`
## before it builds anything; without one the ground is flat.

static var field: LandField = null


## How high the ground is at (x, z).
static func height(p: Vector2) -> float:
	return 0.0 if field == null else field.height(p)


## The way the ground faces at (x, z): straight up where it is level.
static func normal(p: Vector2) -> Vector3:
	return Vector3.UP if field == null else field.normal(p)


## The same spot, put on the ground; `pos.y` is kept as the height above it.
static func place(pos: Vector3) -> Vector3:
	return Vector3(pos.x, pos.y + height(Vector2(pos.x, pos.z)), pos.z)
