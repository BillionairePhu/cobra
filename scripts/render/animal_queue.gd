class_name AnimalQueue
extends Node2D

var _animal_nodes: Dictionary = {}  # int id -> Animal node


# Animals render themselves through _draw(). This queue only keeps spawned
# animal nodes parented here and frees the ones that despawned.
func render_animals(animals: Array[Animal]) -> void:
	var live: Dictionary = {}

	for animal: Animal in animals:
		live[animal.id] = true
		var existing: Animal = _animal_nodes.get(animal.id) as Animal
		if existing != animal:
			if existing != null and is_instance_valid(existing):
				existing.queue_free()
			_animal_nodes[animal.id] = animal
			add_child(animal)

	for animal_id: int in _animal_nodes.keys():
		if live.has(animal_id):
			continue
		var stale: Animal = _animal_nodes[animal_id]
		_animal_nodes.erase(animal_id)
		if is_instance_valid(stale):
			stale.queue_free()
