class_name MapRoad
extends Control
## The road on the journey map: red stitches as far as he has come, and only the needle holes beyond.

const STITCH: float = 17.0
const GAP: float = 10.0
const WIDE: float = 7.0
const THREAD: Color = Color("#C2272D")
const SHINE: Color = Color("#E8605A")
const SHADE: Color = Color(0.1, 0.16, 0.05, 0.4)
const HOLE: Color = Color(0.16, 0.22, 0.08, 0.55)
## Where the road stops at each place of Journey.PLACES, in front of its house, and the bends on the way
## from there to the next one. It goes round the houses: the car is drawn over them.
const STOPS: Array[Vector2] = [
	Vector2(178, 476),
	Vector2(452, 556),
	Vector2(562, 318),
	Vector2(746, 562),
	Vector2(862, 338),
	Vector2(934, 520),
]
const BENDS: Array[Array] = [
	[Vector2(318, 520)],
	[Vector2(552, 510), Vector2(566, 400)],
	[Vector2(630, 384), Vector2(634, 500)],
	[Vector2(866, 520), Vector2(872, 420)],
	[Vector2(918, 368), Vector2(934, 440)],
]
## How round the bends are.
const ROUND: float = 0.19

## How far the thread goes, in places: 2.5 is half way from the third place to the fourth.
var sewn: float = 0.0:
	set(value):
		sewn = value
		queue_redraw()

var _curve: Curve2D = Curve2D.new()
## Where each place is along the road.
var _stops: PackedFloat32Array = []


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var way: Array[Vector2] = []
	for i: int in STOPS.size():
		way.append(STOPS[i])
		if i < BENDS.size():
			way.append_array(BENDS[i])
	for i: int in way.size():
		var lean: Vector2 = (way[mini(i + 1, way.size() - 1)] - way[maxi(i - 1, 0)]) * ROUND
		_curve.add_point(way[i], -lean, lean)
	for stop: Vector2 in STOPS:
		_stops.append(_curve.get_closest_offset(stop))


func _along(places: float) -> float:
	var leg: int = clampi(int(places), 0, _stops.size() - 2)
	return lerpf(_stops[leg], _stops[leg + 1], clampf(places - leg, 0.0, 1.0))


## A point of the road, counted in places.
func point(places: float) -> Vector2:
	return _curve.sample_baked(_along(places), true)


## Which way the road goes there.
func heading(places: float) -> Vector2:
	var here: float = _along(places)
	var length: float = _curve.get_baked_length()
	var from: float = clampf(here - 4.0, 0.0, length - 8.0)
	return _curve.sample_baked(from, true).direction_to(_curve.sample_baked(from + 8.0, true))


func _draw() -> void:
	var done: float = _along(sewn)
	var at: float = 0.0
	while at + STITCH < _curve.get_baked_length():
		var a: Vector2 = _curve.sample_baked(at, true)
		var b: Vector2 = _curve.sample_baked(at + STITCH, true)
		if sewn > 0.0 and at + STITCH * 0.5 <= done:
			_thread(a + Vector2(1.5, 3), b + Vector2(1.5, 3), WIDE, SHADE)
			_thread(a, b, WIDE, THREAD)
			_thread(a + Vector2(0, -1.5), b + Vector2(0, -1.5), WIDE * 0.35, SHINE)
		else:
			for hole: Vector2 in [a, b]:
				draw_circle(hole, 2.6, HOLE, true, -1.0, true)
		at += STITCH + GAP


func _thread(a: Vector2, b: Vector2, wide: float, color: Color) -> void:
	if color.a < 1.0:
		# See-through ends would show twice.
		draw_line(a, b, color, wide, true)
		return
	draw_line(a, b, color, wide, true)
	draw_circle(a, wide / 2.0, color, true, -1.0, true)
	draw_circle(b, wide / 2.0, color, true, -1.0, true)
