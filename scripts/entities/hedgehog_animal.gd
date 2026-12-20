class_name HedgehogAnimal
extends Animal

const SPRITE: Texture2D = preload("res://assets/sprites/hedgehog/hedgehog.png")
const ALERT_RADIUS: int = 5
const REST_CHANCE: float = 0.7

# Hedgehogs spawn facing up and turn to face the direction they run.
var facing: Vector2i = GridUtils.UP

# Idle hop: the hedgehog stays on its cell but bounces now and then.
const HOP_DURATION: float = 0.4
const HOP_HEIGHT: float = 0.35 # in cells
const HOP_PAUSE_MIN: float = 0.8
const HOP_PAUSE_MAX: float = 2.0
const SQUASH: float = 0.18

var _hop_time: float = 0.0
var _wait_time: float = 0.0


func _init() -> void:
	kind = KIND_HEDGEHOG


func _ready() -> void:
	# Stagger hedgehogs so they don't all hop in sync.
	_wait_time = randf_range(0.0, HOP_PAUSE_MAX)


# Starts a hop right now (e.g. when the snake bumps into it).
func hop() -> void:
	_wait_time = 0.0
	_hop_time = 0.001


func _process(delta: float) -> void:
	if _wait_time > 0.0:
		_wait_time -= delta
		return
	_hop_time += delta
	if _hop_time >= HOP_DURATION:
		_hop_time = 0.0
		_wait_time = randf_range(HOP_PAUSE_MIN, HOP_PAUSE_MAX)
	queue_redraw()


func _draw() -> void:
	var t := _hop_time / HOP_DURATION
	var cell := float(GameConstants.CELL_SIZE.y)
	# Parabolic arc: 0 at take-off and landing, 1 at the top.
	var lift := 4.0 * t * (1.0 - t)
	var offset := Vector2(0.0, -lift * HOP_HEIGHT * cell)
	# Squash at take-off and landing, stretch in the air.
	var stretch := lerpf(-SQUASH, SQUASH, lift) if t > 0.0 else 0.0
	var screen_scale := Vector2(1.0 - stretch * 0.6, 1.0 + stretch)
	_draw_sprite(SPRITE, facing, offset, screen_scale)


func senses_snake(snake_cells: Array[Vector2i]) -> bool:
	if snake_cells.is_empty():
		return false
	return _nearest_snake_distance(head, snake_cells) <= ALERT_RADIUS


func tick_move(world_grid: WorldGrid, occupancy: Occupancy, rng: RandomNumberGenerator) -> Dictionary:
	var snake_cells := occupancy.get_snake_cells()
	if not senses_snake(snake_cells):
		return {}
	# Alert hedgehogs usually stop to rest instead of fleeing this tick.
	if rng.randf() < REST_CHANCE:
		return {}

	var current_distance := _nearest_snake_distance(head, snake_cells)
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
