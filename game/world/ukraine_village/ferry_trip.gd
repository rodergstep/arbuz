class_name FerryTrip
extends Node3D
## The end of the prologue: his car rolls onto the river ferry, which sails away ("Bye bye, village! Hello,
## England!"), and the English town opens. This node is the ferry itself, its open bow (-z) at the bank and
## its ramp on the lane.

## The river ferry is the harbour's one, built smaller; its deck is level with the bank.
const SIZE: float = 0.80
const DOWN: float = -0.34
const DECK: float = DOWN + 0.6 * SIZE
## From the ferry's middle to its open bow, and how long its ramp is.
const BOW: float = 2.2
const RAMP_LONG: float = 2.0
## The ferry sails this far up the river (metres), away from the bridges.
const SAIL: int = 26

var town: HillVillage
var land: VillageLand
var _ramp: MeshInstance3D


func setup(the_town: HillVillage) -> void:
	town = the_town
	land = town.land
	global_position = berth(land)
	var to_bank: Vector3 = town.place(&"landing") - global_position
	rotation.y = atan2(-to_bank.x, -to_bank.z)
	var boat: MeshInstance3D = MeshInstance3D.new()
	boat.mesh = RealMaterials.mesh("river_ferry")
	boat.scale = Vector3.ONE * SIZE
	boat.position.y = DOWN
	add_child(boat)
	_ramp = MeshInstance3D.new()
	_ramp.mesh = RealMaterials.mesh("ferry_ramp")
	_ramp.position = Vector3(0, DECK + 0.02, -BOW)
	add_child(_ramp)
	var foot: Vector3 = to_global(Vector3(0, 0, -BOW - RAMP_LONG))
	var rise: float = land.on(foot.x, foot.z, 0.05).y - (global_position.y + _ramp.position.y)
	_ramp.rotation.x = asin(clampf(rise / RAMP_LONG, -0.4, 0.4))


## Where it lies at the landing.
static func berth(on: VillageLand) -> Vector3:
	var water: Vector3 = on.river.points[on.river.nearest(VillageLand.LANDING)]
	var to_bank: Vector2 = (VillageLand.LANDING - Vector2(water.x, water.z)).normalized()
	return water + Vector3(to_bank.x, 0, to_bank.y) * (VillageLand.BASIN - BOW + 0.35)


func play() -> void:
	town.cutscene = true
	var car: Car = town.car
	car.driving = true
	car.stop()
	car.process_mode = Node.PROCESS_MODE_DISABLED
	town.companion.visible = false
	Speech.line("ferry:board", null, true)
	await _board(car).finished
	car.reparent(self)
	Speech.line("ferry:bye")
	Sfx.play(&"horn_ship")
	await _sail().finished
	await town.screens.fade_out()
	town.quest.notify_ferry_done()
	Journey.arriving = true
	get_tree().change_scene_to_file(Town.ENGLAND)


## Up the lane, over the ramp, along the deck: the car drives in nose first and stops at the wheelhouse.
func _board(car: Car) -> Tween:
	var line_up: Vector3 = to_global(Vector3(0, 0, -BOW - RAMP_LONG - 2.0))
	line_up.y = land.field.height(Vector2(line_up.x, line_up.z))
	var hinge: Vector3 = to_global(_ramp.position)
	var foot: Vector3 = _ramp.to_global(Vector3(0, 0.02, -RAMP_LONG))
	var deck: Vector3 = to_global(Vector3(0, DECK, -0.45))
	var far: float = clampf(car.global_position.distance_to(line_up) / 3.0, 0.6, 2.4)
	var board: Tween = create_tween()
	board.tween_property(car, "global_position", line_up, far)
	var turned: float = car.rotation.y + angle_difference(car.rotation.y, rotation.y + PI)
	board.parallel().tween_property(car, "rotation:y", turned, far)
	# Its middle climbs the ramp with the nose first, so it leans with what is under the wheels.
	board.tween_property(car, "global_position", foot, 0.9)
	board.parallel().tween_property(car, "rotation:x", -_ramp.rotation.x, 0.9)
	board.tween_property(car, "global_position", hinge, 0.8)
	board.tween_property(car, "global_position", deck, 1.0).set_ease(Tween.EASE_OUT)
	board.parallel().tween_property(car, "rotation:x", 0.0, 0.5)
	board.tween_property(_ramp, "rotation:x", 1.25, 0.8).set_trans(Tween.TRANS_SINE)
	return board


## Up the winding river.
func _sail() -> Tween:
	var from: int = land.river.nearest(Vector2(global_position.x, global_position.z))
	var sail: Tween = create_tween()
	# Back off into the stream and turn the bow up the river.
	var stream: Vector2 = -land.river.along(from)
	var bow: float = rotation.y + angle_difference(rotation.y, atan2(-stream.x, -stream.y))
	sail.tween_property(self, "global_position", land.river.points[from], 3.0).set_trans(Tween.TRANS_SINE)
	sail.parallel().tween_property(self, "rotation:y", bow, 3.0).set_trans(Tween.TRANS_SINE)
	var go: Callable = func(gone: float) -> void:
		var i: int = maxi(from - int(gone), 1)
		var here: Vector3 = land.river.points[i].lerp(land.river.points[i - 1], gone - int(gone))
		var ahead: Vector3 = here - global_position
		global_position = here
		if Vector2(ahead.x, ahead.z).length() > 0.002:
			rotation.y = lerp_angle(rotation.y, atan2(-ahead.x, -ahead.z), 0.05)
	sail.tween_method(go, 0.0, float(SAIL), 10.0).set_trans(Tween.TRANS_SINE)
	return sail
