class_name RabbitAnimal
extends Animal

const SPRITE: Texture2D = preload("res://assets/sprites/rabbit/rabbit.png")
const ALERT_RADIUS: int = 5
const REST_CHANCE: float = 0.2

# Rabbits spawn standing vertically (up or down, set by the spawner). When
# fleeing they turn to face the direction they run.
var facing: Vector2i = GridUtils.UP


func _init() -> void:
	kind = KIND_RABBIT


func _draw() -> void:
	_draw_sprite(SPRITE, facing)


func senses_snake(snake_cells: Array[Vector2i]) -> bool:
	if snake_cells.is_empty():
		return false
	return _nearest_snake_distance(head, snake_cells) <= ALERT_RADIUS


func tick_move(world_grid: WorldGrid, occupancy: Occupancy, rng: RandomNumberGenerator) -> Dictionary:
	var snake_cells := occupancy.get_snake_cells()
	if snake_cells.is_empty():
		return {}
	var current_distance := _nearest_snake_distance(head, snake_cells)
	if current_distance > ALERT_RADIUS:
		return {}

	# Alert rabbits sometimes stop to rest instead of moving this tick.
	if rng.randf() < REST_CHANCE:
		return {}

	var best_distance := -1
	var best_directions: Array[Vector2i] = []
	for dir: Vector2i in GridUtils.DIRS_4:
		var target: Vector2i = head + dir
		var target_cells: Array[Vector2i] = [target]
		if not Animal.is_footprint_valid(world_grid, occupancy, target_cells, id):
			continue
		var distance := _nearest_snake_distance(target, snake_cells)
		if distance > best_distance:
			best_distance = distance
			best_directions.clear()
			best_directions.append(dir)
		elif distance == best_distance:
			best_directions.append(dir)

	if best_directions.is_empty() or best_distance < current_distance:
		return {}

	var chosen: Vector2i = best_directions[rng.randi_range(0, best_directions.size() - 1)]
	facing = chosen
	var new_head: Vector2i = head + chosen
	var new_cells: Array[Vector2i] = [new_head]
	return {"head": new_head, "cells": new_cells}


func _nearest_snake_distance(cell: Vector2i, snake_cells: Array[Vector2i]) -> int:
	var nearest := 1 << 30
	for snake_cell: Vector2i in snake_cells:
		var distance := absi(cell.x - snake_cell.x) + absi(cell.y - snake_cell.y)
		if distance < nearest:
			nearest = distance
	return nearest
