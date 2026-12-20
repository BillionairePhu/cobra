class_name RabbitAnimal
extends Animal

const SPRITE: Texture2D = preload("res://assets/sprites/rabbit/rabbit.png")
const ALERT_RADIUS: int = 5
const REST_CHANCE: float = 0.2
const JUMP_DIRECTIONS := [
	Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT,
	Vector2i(-1, -1), Vector2i(1, -1), Vector2i(-1, 1), Vector2i(1, 1)
]
const HOP_SECONDS := 0.3
var _hop_from := Vector2.ZERO
var _hop_progress := 1.0

# Rabbits spawn standing vertically (up or down, set by the spawner). When
# fleeing they turn to face the direction they run.
var facing: Vector2i = GridUtils.UP


func _init() -> void:
	kind = KIND_RABBIT


func set_footprint(new_cells: Array[Vector2i], new_head: Vector2i) -> void:
	_hop_from = Vector2((head - new_head) * GameConstants.CELL_SIZE)
	_hop_progress = 0.0
	position = _hop_from
	super.set_footprint(new_cells, new_head)


func _process(delta: float) -> void:
	if _hop_progress >= 1.0:
		return
	_hop_progress = minf(1.0, _hop_progress + delta / HOP_SECONDS)
	position = _hop_from.lerp(Vector2.ZERO, _hop_progress)
	position.y -= GameConstants.CELL_SIZE.y * _hop_progress * (1.0 - _hop_progress)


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

	# Pick among safe escapes so diagonal jumps don't always outrank straight ones.
	var escapes: Array[Vector2i] = []
	for dir: Vector2i in JUMP_DIRECTIONS:
		var target: Vector2i = head + dir
		var target_cells: Array[Vector2i] = [target]
		if not Animal.is_footprint_valid(world_grid, occupancy, target_cells, id):
			continue
		var distance := _nearest_snake_distance(target, snake_cells)
		if distance >= current_distance:
			escapes.append(dir)

	if escapes.is_empty():
		return {}

	var chosen := escapes[rng.randi_range(0, escapes.size() - 1)]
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
