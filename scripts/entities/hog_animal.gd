class_name HogAnimal
extends Animal


func _init() -> void:
	kind = KIND_HOG


func _draw() -> void:
	_draw_footprint(Color(0.6, 0.35, 0.25))


func tick_move(_world_grid: WorldGrid, _occupancy: Occupancy, _rng: RandomNumberGenerator) -> Dictionary:
	return {}
