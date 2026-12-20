class_name Occupancy
extends RefCounted

var _snake_cells: Dictionary = {}  # Vector2i -> true
var _animal_cells: Dictionary = {} # Vector2i -> int (animal id)
var _animals_by_id: Dictionary = {} # int -> Animal


func clear() -> void:
	_snake_cells.clear()
	_animal_cells.clear()
	_animals_by_id.clear()


func set_snake(body: Array[Vector2i]) -> void:
	_snake_cells.clear()
	for cell: Vector2i in body:
		_snake_cells[cell] = true


func occupy_snake(cell: Vector2i) -> void:
	_snake_cells[cell] = true


func vacate_snake(cell: Vector2i) -> void:
	_snake_cells.erase(cell)


func is_snake_occupied(cell: Vector2i) -> bool:
	return _snake_cells.has(cell)


func get_snake_cells() -> Array[Vector2i]:
	var result: Array[Vector2i] = []
	for value: Variant in _snake_cells.keys():
		result.append(value as Vector2i)
	return result


func add_animal(animal: Animal) -> void:
	_animals_by_id[animal.id] = animal
	for cell: Vector2i in animal.cells:
		_animal_cells[cell] = animal.id


func remove_animal(animal_id: int) -> void:
	if not _animals_by_id.has(animal_id):
		return
	var animal: Animal = _animals_by_id[animal_id]
	for cell: Vector2i in animal.cells:
		# Only erase if this cell still belongs to this animal.
		if _animal_cells.has(cell) and int(_animal_cells[cell]) == animal_id:
			_animal_cells.erase(cell)
	_animals_by_id.erase(animal_id)


func get_animal_id_at(cell: Vector2i) -> int:
	if _animal_cells.has(cell):
		return int(_animal_cells[cell])
	return -1


func get_animal(animal_id: int) -> Animal:
	return _animals_by_id.get(animal_id, null)


func has_animal(animal_id: int) -> bool:
	return _animals_by_id.has(animal_id)


func get_animals() -> Array[Animal]:
	var result: Array[Animal] = []
	for value: Variant in _animals_by_id.values():
		var animal := value as Animal
		if animal != null:
			result.append(animal)
	return result


func is_animal_occupied(cell: Vector2i) -> bool:
	return _animal_cells.has(cell)


func is_free(cell: Vector2i) -> bool:
	return not is_snake_occupied(cell) and not is_animal_occupied(cell)


func is_free_for_animal(cell: Vector2i, ignore_id: int = -1) -> bool:
	if is_snake_occupied(cell):
		return false
	if _animal_cells.has(cell):
		return int(_animal_cells[cell]) == ignore_id
	return true
