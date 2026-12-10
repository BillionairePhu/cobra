class_name GridUtils
extends RefCounted

const UP: Vector2i = Vector2i(0, -1)
const DOWN: Vector2i = Vector2i(0, 1)
const LEFT: Vector2i = Vector2i(-1, 0)
const RIGHT: Vector2i = Vector2i(1, 0)

const DIRS_4: Array[Vector2i] = [UP, DOWN, LEFT, RIGHT]


static func is_reverse(a: Vector2i, b: Vector2i) -> bool:
	return a != Vector2i.ZERO and a == -b


static func is_cardinal(dir: Vector2i) -> bool:
	return dir in DIRS_4


static func cell_to_chunk(cell: Vector2i, chunk_size: int = GameConstants.CHUNK_SIZE) -> Vector2i:
	return Vector2i(
		floori(float(cell.x) / float(chunk_size)),
		floori(float(cell.y) / float(chunk_size))
	)


static func cell_to_local(cell: Vector2i, chunk_size: int = GameConstants.CHUNK_SIZE) -> Vector2i:
	var chunk := cell_to_chunk(cell, chunk_size)
	return cell - chunk * chunk_size
