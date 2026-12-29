class_name Animal
extends Node2D

const KIND_MOUSE: StringName = &"mouse"
const KIND_HEDGEHOG: StringName = &"hedgehog"
const KIND_RABBIT: StringName = &"rabbit"

var id: int = 0
var kind: StringName = KIND_MOUSE
var cells: Array[Vector2i] = []
var head: Vector2i = Vector2i.ZERO


func occupies(cell: Vector2i) -> bool:
	return cells.has(cell)


func set_footprint(new_cells: Array[Vector2i], new_head: Vector2i) -> void:
	cells = new_cells
	head = new_head
	queue_redraw()


func tick_move(_world_grid: WorldGrid, _occupancy: Occupancy, _rng: RandomNumberGenerator) -> Dictionary:
	# Override in subclasses. Return {} for no move, or {"cells": Array[Vector2i], "head": Vector2i}.
	return {}


func senses_snake(snake_cells: Array[Vector2i], alert_radius: int) -> bool:
	if snake_cells.is_empty():
		return false
	return nearest_snake_distance(head, snake_cells) <= alert_radius


func nearest_snake_distance(cell: Vector2i, snake_cells: Array[Vector2i]) -> int:
	var nearest := 1 << 30
	for snake_cell: Vector2i in snake_cells:
		var distance := absi(cell.x - snake_cell.x) + absi(cell.y - snake_cell.y)
		if distance < nearest:
			nearest = distance
	return nearest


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


# offset and screen_scale are in screen space, so a hop can lift and squash
# the sprite the same way whichever direction it faces.
func _draw_sprite(texture: Texture2D, facing: Vector2i = GridUtils.RIGHT, offset: Vector2 = Vector2.ZERO, screen_scale: Vector2 = Vector2.ONE) -> void:
	# Center the square artwork between the first and last occupied cells.
	var size := Vector2(GameConstants.CELL_SIZE)
	var center := Vector2(cells.front() + cells.back() + Vector2i.ONE) * size * 0.5
	var local_scale := screen_scale
	if facing.x == 0:
		local_scale = Vector2(screen_scale.y, screen_scale.x)
	# Keep the bottom edge planted while squashing, so it lands on the ground.
	var ground_fix := Vector2(0.0, size.y * 0.5 * (1.0 - screen_scale.y))
	draw_set_transform(center + offset + ground_fix, Vector2(facing).angle(), local_scale)
	draw_texture_rect(texture, Rect2(-size * 0.5, size), false)
	draw_set_transform(Vector2.ZERO)


# Draws every cell of the footprint. Concrete animals call this from _draw()
# with their own colour (or draw their own shapes entirely).
func _draw_footprint(color: Color) -> void:
	var cell_size := Vector2(GameConstants.CELL_SIZE)
	for cell: Vector2i in cells:
		var origin := Vector2(cell.x * cell_size.x, cell.y * cell_size.y)
		draw_rect(Rect2(origin, cell_size), color)
