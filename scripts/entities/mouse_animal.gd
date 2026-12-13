class_name MouseAnimal
extends Animal


func _init() -> void:
	kind = KIND_MOUSE


func _draw() -> void:
	_draw_footprint(Color(0.7, 0.7, 0.7))


func tick_move(_world_grid: WorldGrid, _occupancy: Occupancy, _rng: RandomNumberGenerator) -> Dictionary:
	return {}
