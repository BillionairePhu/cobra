class_name Animal
extends RefCounted

const KIND_MOUSE: StringName = &"mouse"
const KIND_FROG: StringName = &"frog"
const KIND_RABBIT: StringName = &"rabbit"
const KIND_HOG: StringName = &"hog"

var id: int = 0
var kind: StringName = KIND_MOUSE
var cells: Array[Vector2i] = []
var head: Vector2i = Vector2i.ZERO


func occupies(cell: Vector2i) -> bool:
	return cells.has(cell)


func tick_move(_world_grid: WorldGrid, _occupancy: Occupancy, _rng: RandomNumberGenerator) -> Dictionary:
	# Override in subclasses. Return {} for no move, or {"cells": Array[Vector2i], "head": Vector2i}.
	return {}


static func is_footprint_valid(world_grid: WorldGrid, occupancy: Occupancy, candidate_cells: Array[Vector2i], ignore_animal_id: int) -> bool:
	if candidate_cells.is_empty():
		return false

	var seen: Dictionary = {}
	for cell: Vector2i in candidate_cells:
		if seen.has(cell):
			return false
		seen[cell] = true
		if not world_grid.is_passable(cell):
			return false
		if not occupancy.is_free_for_animal(cell, ignore_animal_id):
			return false
	return true
