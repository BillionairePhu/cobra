class_name MouseAnimal
extends Animal

const SPRITE: Texture2D = preload("res://assets/sprites/mouse.png")


func _init() -> void:
	kind = KIND_MOUSE


func _draw() -> void:
	_draw_sprite(SPRITE)


func tick_move(_world_grid: WorldGrid, _occupancy: Occupancy, _rng: RandomNumberGenerator) -> Dictionary:
	return {}
