class_name AnimalSpawner
extends Node

const MAX_ANIMALS: int = 18
const SPAWN_ATTEMPTS_PER_TICK: int = 2
const SPAWN_CHANCE: float = 0.45
const SPAWN_MARGIN: int = 3
const DESPAWN_RADIUS: int = 36

var rng := RandomNumberGenerator.new()
var next_id: int = 1


func reset(seed_value: int = 0) -> void:
	rng.seed = seed_value
	next_id = 1


func tick(world_grid: WorldGrid, occupancy: Occupancy, visible_rect: Rect2i) -> void:
	_despawn_far(occupancy, visible_rect)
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
	var roll := rng.randi_range(1, 100)
	if roll <= 35:
		return Animal.KIND_MOUSE
	if roll <= 60:
		return Animal.KIND_FROG
	if roll <= 85:
		return Animal.KIND_RABBIT
	return Animal.KIND_HOG


func _pick_spawn_anchor(visible_rect: Rect2i) -> Vector2i:
	var side := rng.randi_range(0, 3)
	var margin := SPAWN_MARGIN
	var distance := rng.randi_range(margin, margin + 6)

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
			animal.cells = [anchor]
			animal.head = anchor
		Animal.KIND_FROG:
			animal = FrogAnimal.new()
			animal.cells = [anchor]
			animal.head = anchor
		Animal.KIND_RABBIT:
			animal = RabbitAnimal.new()
			animal.head = anchor
			animal.cells = _make_rabbit_cells(anchor, GridUtils.RIGHT)
		Animal.KIND_HOG:
			animal = HogAnimal.new()
			animal.head = anchor
			animal.cells = _make_hog_cells(anchor)
		_:
			animal = MouseAnimal.new()
			animal.cells = [anchor]
			animal.head = anchor

	if animal.cells.is_empty():
		animal.free()
		return null
	return animal


func _despawn_far(occupancy: Occupancy, visible_rect: Rect2i) -> void:
	var center := visible_rect.position + Vector2i(visible_rect.size.x / 2, visible_rect.size.y / 2)
	var to_remove: Array[int] = []
	for animal: Animal in occupancy.get_animals():
		if _is_far(animal, center):
			to_remove.append(animal.id)
	for animal_id: int in to_remove:
		occupancy.remove_animal(animal_id)


func _is_far(animal: Animal, center: Vector2i) -> bool:
	for cell: Vector2i in animal.cells:
		if absi(cell.x - center.x) <= DESPAWN_RADIUS and absi(cell.y - center.y) <= DESPAWN_RADIUS:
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


func _make_rabbit_cells(head: Vector2i, body_dir: Vector2i) -> Array[Vector2i]:
	return [head, head + body_dir]


func _make_hog_cells(anchor: Vector2i) -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	for y in range(3):
		for x in range(2):
			cells.append(anchor + Vector2i(x, y))
	return cells
