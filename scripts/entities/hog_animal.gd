class_name HogAnimal
extends Animal


func _init() -> void:
	kind = KIND_HOG


func tick_move(_world_grid: WorldGrid, _occupancy: Occupancy, _rng: RandomNumberGenerator) -> Dictionary:
	return {}
