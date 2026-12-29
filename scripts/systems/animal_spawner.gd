class_name AnimalSpawner
extends Node

const MAX_ANIMALS: int = 18
const SPAWN_ATTEMPTS_PER_TICK: int = 2
const SPAWN_CHANCE: float = 0.55
const SPAWN_MARGIN: int = 3
# Spawns land 2-5 cells outside the visible rect (which already has a 2-cell
# margin past the screen edge).
const SPAWN_DISTANCE_MIN: int = 2
const SPAWN_DISTANCE_MAX: int = 5
# Animals despawn once every cell is more than this many cells beyond the
# visible rect's half-size, measured from the snake's head. It must stay above
# SPAWN_DISTANCE_MAX (+1 for camera lag) so fresh spawns are never culled and
# nothing on screen ever vanishes. With the default 20x12-cell view this is
# about 18 cells left/right and 14 cells up/down from the head.
const DESPAWN_MARGIN: int = 6

var rng := RandomNumberGenerator.new()
var next_id: int = 1
var _free_mode := false


func reset(seed_value: int = 0, free_mode: bool = false) -> void:
	rng.seed = seed_value
	next_id = 1
	_free_mode = free_mode


func tick(world_grid: WorldGrid, occupancy: Occupancy, visible_rect: Rect2i, snake_head: Vector2i) -> void:
	_despawn_far(occupancy, visible_rect, snake_head)
	_move_animals(world_grid, occupancy)
	_spawn_random(world_grid, occupancy, visible_rect)


func _spawn_random(world_grid: WorldGrid, occupancy: Occupancy, visible_rect: Rect2i) -> void:
	if occupancy.get_animals().size() >= MAX_ANIMALS:
		return
	if rng.randf() > SPAWN_CHANCE:
		return

	for _i in range(SPAWN_ATTEMPTS_PER_TICK):
		var kind := _pick_kind()
		var anchor := _pick_spawn_anchor(visible_rect)
		var animal := _build_animal(kind, anchor)
		if animal == null:
			continue
		if not Animal.is_footprint_valid(world_grid, occupancy, animal.cells, -1):
			animal.free()
			continue

		animal.id = next_id
		next_id += 1
		occupancy.add_animal(animal)
		return


func _pick_kind() -> StringName:
	# Weights: mouse 47%, rabbit 33%, hedgehog 20%.
	var roll := rng.randi_range(1, 100)
	if roll <= 47:
		return Animal.KIND_MOUSE
	if roll <= 80:
		return Animal.KIND_RABBIT
	return Animal.KIND_HEDGEHOG


func _pick_spawn_anchor(visible_rect: Rect2i) -> Vector2i:
	var side := rng.randi_range(0, 3)
	var margin := SPAWN_MARGIN
	var distance := rng.randi_range(SPAWN_DISTANCE_MIN, SPAWN_DISTANCE_MAX)

	match side:
		0: # top
			return Vector2i(rng.randi_range(visible_rect.position.x - margin, visible_rect.end.x + margin), visible_rect.position.y - distance)
		1: # bottom
			return Vector2i(rng.randi_range(visible_rect.position.x - margin, visible_rect.end.x + margin), visible_rect.end.y + distance)
		2: # left
			return Vector2i(visible_rect.position.x - distance, rng.randi_range(visible_rect.position.y - margin, visible_rect.end.y + margin))
		_:
			return Vector2i(visible_rect.end.x + distance, rng.randi_range(visible_rect.position.y - margin, visible_rect.end.y + margin))


func _build_animal(kind: StringName, anchor: Vector2i) -> Animal:
	var animal: Animal

	match kind:
		Animal.KIND_MOUSE:
			animal = MouseAnimal.new()
			(animal as MouseAnimal).facing = _pick_vertical_facing()
			animal.cells = [anchor]
			animal.head = anchor
		Animal.KIND_RABBIT:
			animal = RabbitAnimal.new()
			(animal as RabbitAnimal).facing = _pick_vertical_facing()
			animal.head = anchor
			animal.cells = [anchor]
		Animal.KIND_HEDGEHOG:
			animal = HedgehogAnimal.new()
			animal.head = anchor
			animal.cells = [anchor]
		_:
			animal = MouseAnimal.new()
			animal.cells = [anchor]
			animal.head = anchor

	if animal.cells.is_empty():
		animal.free()
		return null
	return animal


func _pick_vertical_facing() -> Vector2i:
	return GridUtils.UP if rng.randi_range(0, 1) == 0 else GridUtils.DOWN


func _despawn_far(occupancy: Occupancy, visible_rect: Rect2i, snake_head: Vector2i) -> void:
	var radius := Vector2i(
		floori(visible_rect.size.x / 2.0) + DESPAWN_MARGIN,
		floori(visible_rect.size.y / 2.0) + DESPAWN_MARGIN
	)
	var to_remove: Array[int] = []
	for animal: Animal in occupancy.get_animals():
		if _is_far(animal, snake_head, radius):
			to_remove.append(animal.id)
	for animal_id: int in to_remove:
		occupancy.remove_animal(animal_id)


func _is_far(animal: Animal, center: Vector2i, radius: Vector2i) -> bool:
	for cell: Vector2i in animal.cells:
		if absi(cell.x - center.x) <= radius.x and absi(cell.y - center.y) <= radius.y:
			return false
	return true


func _move_animals(world_grid: WorldGrid, occupancy: Occupancy) -> void:
	var animals := occupancy.get_animals()
	for animal: Animal in animals:
		if not occupancy.has_animal(animal.id):
			continue

		var move := animal.tick_move(world_grid, occupancy, rng)
		if move.is_empty():
			continue

		var new_head: Vector2i = move.get("head", animal.head)
		var new_cells := _to_vector2i_array(move.get("cells", []))
		if new_cells.is_empty():
			continue
		if not Animal.is_footprint_valid(world_grid, occupancy, new_cells, animal.id):
			continue

		_apply_move(occupancy, animal, new_cells, new_head)


func _apply_move(occupancy: Occupancy, animal: Animal, new_cells: Array[Vector2i], new_head: Vector2i) -> void:
	occupancy.remove_animal(animal.id)
	animal.set_footprint(new_cells, new_head)
	occupancy.add_animal(animal)


func _to_vector2i_array(value: Variant) -> Array[Vector2i]:
	var result: Array[Vector2i] = []
	if value is Array:
		for item: Variant in (value as Array):
			if item is Vector2i:
				result.append(item as Vector2i)
	return result


func spawn_debug_animals(world_grid: WorldGrid, occupancy: Occupancy, snake_head: Vector2i) -> void:
	var kinds := [Animal.KIND_MOUSE, Animal.KIND_RABBIT, Animal.KIND_HEDGEHOG]
	for kind: StringName in kinds:
		var spawned := false
		for r in range(2, 8):
			if spawned:
				break
			for dx in range(-r, r + 1):
				if spawned:
					break
				for dy in range(-r, r + 1):
					if absi(dx) < 2 and absi(dy) < 2:
						continue
					var cell := snake_head + Vector2i(dx, dy)
					if world_grid.is_passable(cell) and occupancy.is_free_for_animal(cell, -1):
						var animal := _build_animal(kind, cell)
						if animal != null:
							if Animal.is_footprint_valid(world_grid, occupancy, animal.cells, -1):
								animal.id = next_id
								next_id += 1
								occupancy.add_animal(animal)
								spawned = true
								break
							else:
								animal.free()
