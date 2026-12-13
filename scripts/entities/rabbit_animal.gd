class_name RabbitAnimal
extends Animal


func _init() -> void:
	kind = KIND_RABBIT


func _draw() -> void:
	_draw_footprint(Color(0.85, 0.75, 0.6))


func tick_move(world_grid: WorldGrid, occupancy: Occupancy, rng: RandomNumberGenerator) -> Dictionary:
	var candidate_moves: Array[Dictionary] = []

	for dir: Vector2i in GridUtils.DIRS_4:
		var new_head: Vector2i = head + dir
		for body_dir: Vector2i in GridUtils.DIRS_4:
			var body_cell: Vector2i = new_head + body_dir
			if body_cell == new_head:
				continue

			var new_cells: Array[Vector2i] = [new_head, body_cell]
			if not Animal.is_footprint_valid(world_grid, occupancy, new_cells, id):
				continue

			candidate_moves.append({"head": new_head, "cells": new_cells})

	if candidate_moves.is_empty():
		return {}

	var pick: Dictionary = candidate_moves[rng.randi_range(0, candidate_moves.size() - 1)]
	var new_head: Vector2i = pick["head"]
	var new_cells: Array[Vector2i] = []
	for value: Variant in (pick["cells"] as Array):
		new_cells.append(value as Vector2i)

	return {"head": new_head, "cells": new_cells}
