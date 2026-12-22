class_name Models
extends RefCounted
## Makes a thing's model by its game name: a person (PeopleModel), an animal with joints (AnimalMoves) or a
## model from assets/models/village with its real materials on (RealMaterials).


## True when a model has this name; the other things are put together in Props.
static func has(thing: String) -> bool:
	return PeopleModel.VILLAGERS.has(thing) or RealMaterials.MODELS.has(thing)


static func make(thing: String) -> Node3D:
	if PeopleModel.VILLAGERS.has(thing):
		return PeopleModel.make(thing)
	if RealMaterials.ANIMALS.has(thing):
		return AnimalMoves.make(thing, load("%s/%s.glb" % [RealMaterials.MODELS_DIR, thing]))
	var model: Node3D = Node3D.new()
	model.name = thing
	var part: MeshInstance3D = MeshInstance3D.new()
	part.mesh = mesh(thing)
	model.add_child(part)
	return model


## The whole model as one mesh, for many copies or a single prop.
static func mesh(thing: String) -> ArrayMesh:
	return RealMaterials.mesh(RealMaterials.FILES.get(thing, thing))
