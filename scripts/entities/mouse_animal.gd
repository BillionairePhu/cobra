class_name MouseAnimal
extends Animal


func _init() -> void:
	kind = KIND_MOUSE


func tick_move(_world_grid: WorldGrid, _occupancy: Occupancy, _rng: RandomNumberGenerator) -> Dictionary:
	return {}
