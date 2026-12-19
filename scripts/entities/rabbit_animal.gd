class_name RabbitAnimal
extends Animal

const SPRITE: Texture2D = preload("res://assets/sprites/rabbit.png")
const VISION_CELLS: int = 3

# Rabbits spawn standing vertically (up or down, set by the spawner). When
# fleeing they turn to face the direction they run.
var facing: Vector2i = GridUtils.UP


func _init() -> void:
	kind = KIND_RABBIT


func _draw() -> void:
	_draw_sprite(SPRITE, facing)


func sees_snake(world_grid: WorldGrid, occupancy: Occupancy) -> bool:
	var in_bush := world_grid.get_tile(head) == GridTypes.TileType.BUSH
	for step in range(1, VISION_CELLS + 1):
		var cell := head + facing * step
		var tile := world_grid.get_tile(cell)
		if tile == GridTypes.TileType.ROCK:
			break
		if tile == GridTypes.TileType.BUSH and not in_bush:
			break
		if occupancy.is_snake_occupied(cell):
			return true
	return false


func tick_move(world_grid: WorldGrid, occupancy: Occupancy, rng: RandomNumberGenerator) -> Dictionary:
	if not sees_snake(world_grid, occupancy):
		return {}

	var free_directions: Array[Vector2i] = []
	for dir: Vector2i in GridUtils.DIRS_4:
		if dir == facing:
			continue
		var target: Vector2i = head + dir
		var target_cells: Array[Vector2i] = [target]
		if Animal.is_footprint_valid(world_grid, occupancy, target_cells, id):
			free_directions.append(dir)

	if free_directions.is_empty():
		return {}

	var chosen: Vector2i = free_directions[rng.randi_range(0, free_directions.size() - 1)]
	facing = chosen
	var new_head: Vector2i = head + chosen
	var new_cells: Array[Vector2i] = [new_head]
	return {"head": new_head, "cells": new_cells}
