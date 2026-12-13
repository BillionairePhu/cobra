class_name FrogAnimal
extends Animal


func _init() -> void:
	kind = KIND_FROG


func _draw() -> void:
	_draw_footprint(Color(0.2, 0.8, 0.4))


func tick_move(world_grid: WorldGrid, occupancy: Occupancy, rng: RandomNumberGenerator) -> Dictionary:
	# 50% chance to stay still.
	if rng.randf() < 0.5:
		return {}

	var dirs: Array[Vector2i] = []
	for d: Vector2i in GridUtils.DIRS_4:
		dirs.append(d)
	dirs.shuffle()

	for dir: Vector2i in dirs:
		var target: Vector2i = head + dir
		var target_cells: Array[Vector2i] = [target]
		if Animal.is_footprint_valid(world_grid, occupancy, target_cells, id):
			return {"cells": target_cells, "head": target}

	return {}
