class_name TownLand
extends RefCounted
## What every shaped town has: its height field, its roads, its house plots and the far land that joins on
## at the rim. VillageLand and HarbourLand say where the hills, the water and the houses are.

## Half the side of the shaped ground; coarser far land joins on at its rim.
const REACH: float = 60.0
## Far land: a square this wide, on a coarse grid.
const FAR_SIZE: float = 480.0
const FAR_CELL: float = 2.5

var field: LandField = LandField.new(REACH)
var loop: LandPath
## All cart roads, lanes and footpaths, the loop first.
var ways: Array[LandPath] = []
## Where he may go: a closed ring.
var rim: LandPath
## The houses: x, z, turned from facing south (degrees, + is towards the east), half its plot.
var plots: Dictionary[StringName, Array] = {}
## The ground each house stands on.
var floors: Dictionary[StringName, float] = {}

var _ring: PackedVector2Array = PackedVector2Array()


static func _noise(number: int, often: float) -> FastNoiseLite:
	var noise: FastNoiseLite = FastNoiseLite.new()
	noise.seed = number
	noise.frequency = often
	return noise


## The land beyond the shaped square.
func far_ground(_p: Vector2) -> float:
	return 0.0


func _branch(
	through: Array[Vector2], width: float, wheels: bool = true, steepest: float = 0.138, sunk: float = 0.0
) -> void:
	var way: LandPath = LandPath.lay(
		PackedVector2Array(through), width, 0.12 if wheels else 0.06, false, wheels
	)
	var fixed: Dictionary[int, float] = {}
	# It starts on the loop, at the loop's own level.
	var from: int = loop.nearest(way.flat(0))
	if loop.flat(from).distance_to(way.flat(0)) < 3.0:
		fixed[0] = loop.points[from].y
	way.level_road(field.height, steepest if wheels else 0.36, fixed)
	if sunk > 0.0:
		# Hundreds of years of carts and rain: the lane lies below its banks.
		for i: int in way.size():
			var t: float = float(i) / (way.size() - 1)
			way.points[i].y -= sunk * smoothstep(0.12, 0.34, t) * smoothstep(0.86, 0.66, t)
	ways.append(way)


## A spot on the ground, `lift` metres above it.
func on(x: float, z: float, lift: float = 0.0) -> Vector3:
	return Vector3(x, field.height(Vector2(x, z)) + lift, z)


## A spot beside a house, in the house's own (x, z): z towards its front.
func by_house(key: StringName, offset: Vector2) -> Vector2:
	var row: Array = plots[key]
	return (row[0] as Vector2) + offset.rotated(-deg_to_rad(row[1]))


## True inside the ring he may walk in.
func inside(p: Vector2) -> bool:
	if _ring.is_empty():
		for i: int in range(0, rim.size(), 4):
			_ring.append(rim.flat(i))
	return Geometry2D.is_point_in_polygon(p, _ring)


## Everything beyond the shaped square, sharing its rim: no seam and no step.
func far_mesh() -> MeshInstance3D:
	var st: SurfaceTool = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var cells: int = int(FAR_SIZE / FAR_CELL)
	var row: int = cells + 1
	for j: int in row:
		for i: int in row:
			var p: Vector2 = Vector2(i, j) * FAR_CELL - Vector2.ONE * FAR_SIZE / 2.0
			var within: bool = maxf(absf(p.x), absf(p.y)) < REACH
			st.add_vertex(Vector3(p.x, 0.0 if within else far_ground(p), p.y))
	for j: int in cells:
		for i: int in cells:
			var middle: Vector2 = (
				(Vector2(i, j) + Vector2.ONE * 0.5) * FAR_CELL - Vector2.ONE * FAR_SIZE / 2.0
			)
			if maxf(absf(middle.x), absf(middle.y)) < REACH:
				continue
			var a: int = j * row + i
			for k: int in [a, a + 1, a + row, a + 1, a + row + 1, a + row]:
				st.add_index(k)
	st.generate_normals()
	var land: MeshInstance3D = MeshInstance3D.new()
	land.mesh = st.commit()
	land.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return land
